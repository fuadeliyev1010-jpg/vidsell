import 'package:vidsell/models/enums/product_status.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/video/feed_item.dart';

List<FeedItem> retainActiveFeedItems(Iterable<FeedItem> items) {
  final activeItems = <FeedItem>[];
  for (final item in items) {
    final products = item.products;
    final activeProducts = products
        .where((product) => product.status == ProductStatus.active)
        .toList(growable: false);
    if (activeProducts.isEmpty) continue;
    activeItems.add(
      activeProducts.length == products.length
          ? item
          : item.copyWith(products: activeProducts),
    );
  }
  return activeItems;
}

List<Product> retainActiveProducts(Iterable<Product> products) => products
    .where(
      (product) =>
          product.status == null || product.status == ProductStatus.active,
    )
    .toList(growable: false);
