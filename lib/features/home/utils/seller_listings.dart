import 'package:vidsell/models/enums/product_status.dart';
import 'package:vidsell/models/product/product.dart';

bool isOwnSeller(String? currentUserId, String? sellerId) =>
    currentUserId != null &&
    currentUserId.isNotEmpty &&
    sellerId != null &&
    currentUserId == sellerId;

List<Product> activeSellerListings(
  Iterable<Product> products, {
  required String sellerId,
  required String excludedProductId,
}) {
  final seenIds = <String>{};
  return products
      .where(
        (product) =>
            product.sellerId == sellerId &&
            product.id != excludedProductId &&
            product.status == ProductStatus.active &&
            seenIds.add(product.id),
      )
      .toList(growable: false);
}
