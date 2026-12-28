import 'package:vidsell/features/new_listing/models/listing_draft.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/enums/product_condition.dart';

class ListingEdit {
  const ListingEdit({
    required this.title,
    required this.price,
    required this.description,
    required this.city,
    required this.photos,
    required this.brand,
    required this.model,
    required this.color,
    required this.storage,
    this.condition,
  });
  final String title, description, city, brand, model, color, storage;
  final double price;
  final List<String> photos;
  final ProductCondition? condition;

  Map<String, dynamic> toJson(List<String> urls) => {
    'title': title,
    'price': price,
    'description': description,
    'city': city,
    'brand': brand,
    'modelName': model,
    'color': color,
    'storage': storage,
    if (condition != null && condition != ProductCondition.unknown)
      'condition': condition!.code,
    'imageUrls': urls,
  };
}

abstract interface class ListingRepository {
  /// Upload local images and retain already hosted URLs in their original order.
  Future<List<String>> uploadImages(List<String> localPaths);

  Future<Product> createListing(ListingDraft draft);
  Future<Product> updateListing(Product original, ListingEdit changes);
}

class ProductVideoAttachmentException implements Exception {
  const ProductVideoAttachmentException({
    required this.product,
    required this.cause,
    required this.retry,
  });

  final Product product;
  final Object cause;
  final Future<Product> Function() retry;
}
