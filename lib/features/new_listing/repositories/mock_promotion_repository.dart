import 'package:vidsell/features/new_listing/repositories/promotion_repository.dart';
import 'package:vidsell/models/promotion/promotion_package.dart';
import 'package:vidsell/models/promotion/promotion_purchase.dart';

class MockPromotionRepository implements PromotionRepository {
  @override
  Future<PromotionCatalog> fetchPackages() async =>
      const PromotionCatalog(freeQuotaConfigured: false, packages: []);

  @override
  Future<PromotionPurchase> purchaseProduct({
    required String productId,
    required String packageCode,
    required String requestKey,
  }) async {
    if (productId.trim().isEmpty ||
        packageCode.trim().isEmpty ||
        requestKey.trim().isEmpty) {
      throw ArgumentError('Invalid product promotion request.');
    }
    throw StateError('Mock promotion packages are not configured.');
  }

  @override
  Future<PromotionPurchase> fetchPurchase(String purchaseId) async =>
      throw UnsupportedError('Promotion purchase lookup is not available.');
}
