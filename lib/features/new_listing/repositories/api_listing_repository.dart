import 'dart:io';

import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/image_upload_repository.dart';
import 'package:vidsell/features/new_listing/models/listing_draft.dart';
import 'package:vidsell/features/new_listing/repositories/api_video_repository.dart';
import 'package:vidsell/features/new_listing/repositories/listing_repository.dart';
import 'package:vidsell/models/enums/product_category.dart';
import 'package:vidsell/models/enums/product_condition.dart';
import 'package:vidsell/models/enums/product_subcategory.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/product/product_request.dart';

class ApiListingRepository implements ListingRepository {
  ApiListingRepository(this._client, {ImageUploadRepository? images})
    : _images = images ?? ApiImageUploadRepository(_client);

  final ApiClient _client;
  final ImageUploadRepository _images;

  ApiVideoRepository get _videos => ApiVideoRepository(_client);

  @override
  Future<List<String>> uploadImages(List<String> localPaths) async {
    return [
      for (final path in localPaths)
        if (path.isNotEmpty)
          _isRemoteUrl(path) ? path : await _images.uploadImage(File(path)),
    ];
  }

  @override
  Future<Product> createListing(ListingDraft draft) async {
    if (draft.videoPaths.length > 1) {
      throw StateError('A product can be tagged to only one video.');
    }

    final request = ProductRequest(
      title: draft.title,
      price: draft.price,
      currency: draft.currency,
      description: draft.description,
      category: _category(draft.categoryId),
      subcategory: draft.subcategoryId.isEmpty
          ? null
          : ProductSubcategory.fromCode(draft.subcategoryId),
      city: draft.city,
      condition: _condition(draft.condition),
      brand: draft.brand.isEmpty ? null : draft.brand,
      modelName: draft.model.isEmpty ? null : draft.model,
      imageUrls: await uploadImages(
        {...draft.videoCoverPaths, ...draft.imagePaths}.toList(),
      ),
    );
    final data = await _client.post('/products', data: request.toJson());
    if (data is! Map<String, dynamic>) {
      throw StateError('Invalid product response.');
    }
    final product = Product.fromJson(data, mediaOrigin: _client.mediaOrigin);
    if (product.id.trim().isEmpty) {
      throw StateError('Product response has no ID.');
    }
    if (product.status == null) {
      throw StateError('Product response has no status.');
    }

    if (draft.videoPaths.isNotEmpty) {
      return _attachVideo(product, draft.videoPaths.single);
    }
    return product;
  }

  Future<Product> _attachVideo(
    Product product,
    String path, {
    String? videoId,
  }) async {
    try {
      if (videoId == null) {
        final uploaded = await _videos.upload(path);
        if (uploaded.id.isEmpty) throw StateError('Video response has no ID.');
        videoId = uploaded.id;
      }
      final processed = await _videos.waitUntilProcessed(videoId);
      if (!processed.productIds.contains(product.id)) {
        await _videos.tagProduct(videoId, product.id);
      }
      return product;
    } catch (error) {
      // A terminal processing failure needs a fresh upload. A timeout or
      // network failure can resume at the existing video.
      final resumeId = error is VideoProcessingFailed ? null : videoId;
      throw ProductVideoAttachmentException(
        product: product,
        cause: error,
        retry: () => _attachVideo(product, path, videoId: resumeId),
      );
    }
  }

  ProductCategory _category(String categoryId) {
    final categoryCode = switch (categoryId) {
      'electronics' => 'ELECTRONICS',
      'vehicles' || 'transport' => 'TRANSPORT',
      'real-estate' => 'REAL_ESTATE',
      'home-appliances' => 'HOME_APPLIANCES',
      'special-occasion-clothing' => 'SPECIAL_OCCASION',
      'cosmetics' => 'COSMETICS',
      _ => categoryId,
    };
    final category = ProductCategory.fromCode(categoryCode);
    if (category == null || category == ProductCategory.unknown) {
      throw StateError('Unsupported product category.');
    }
    return category;
  }

  ProductCondition _condition(ListingCondition condition) =>
      switch (condition) {
        ListingCondition.newItem => ProductCondition.newCondition,
        ListingCondition.used => ProductCondition.used,
      };

  bool _isRemoteUrl(String value) =>
      value.startsWith('http://') || value.startsWith('https://');
}
