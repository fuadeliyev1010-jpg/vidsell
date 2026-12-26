import 'package:vidsell/models/promotion/promotion_package.dart';
import 'package:vidsell/models/promotion/promotion_purchase.dart';

abstract interface class PromotionRepository {
  Future<PromotionCatalog> fetchPackages();

  Future<PromotionPurchase> purchaseProduct({
    required String productId,
    required String packageCode,
    required String requestKey,
  });

  Future<PromotionPurchase> fetchPurchase(String purchaseId);
}
