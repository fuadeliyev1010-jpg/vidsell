import 'package:vidsell/models/enums/product_status.dart';
import 'package:vidsell/models/product/product.dart';

abstract interface class UserListingRepository {
  Future<List<Product>> fetchMyListings({ProductStatus? status});
  Future<void> activateListing(String listingId);
  Future<void> deactivateListing(String listingId);
  Future<void> markListingSold(String listingId);
  Future<void> deleteListing(String listingId);
}
