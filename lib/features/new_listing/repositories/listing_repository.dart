import 'package:vidsell/features/new_listing/models/listing_draft.dart';
import 'package:vidsell/models/product/product.dart';

abstract interface class ListingRepository {
  /// Upload local images and retain already hosted URLs in their original order.
  Future<List<String>> uploadImages(List<String> localPaths);

  Future<Product> createListing(ListingDraft draft);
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
