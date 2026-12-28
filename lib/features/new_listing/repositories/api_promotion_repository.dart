import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/config/feature_flags.dart';
import 'package:vidsell/models/promotion/promotion_package.dart';
import 'package:vidsell/models/promotion/promotion_purchase.dart';
import 'package:vidsell/features/new_listing/repositories/promotion_repository.dart';

class ApiPromotionRepository implements PromotionRepository {
  ApiPromotionRepository(this._client, {FeatureFlags? featureFlags})
    : _featureFlags = featureFlags;

  final ApiClient _client;
  final FeatureFlags? _featureFlags;

  void _requirePromotionsEnabled() {
    if (_featureFlags != null && !_featureFlags.promotionsEnabled) {
      throw StateError('Promotions feature is disabled.');
    }
  }

  Future<Map<String, int>> remainingQuota() async {
    _requirePromotionsEnabled();
    final data = await _client.get('/promotions/availability');
    if (data is! Map || data['plans'] is! List) return {};
    return {
      for (final plan in (data['plans'] as List).whereType<Map>())
        if (plan['type'] is String &&
            plan['freeRemaining'] is int &&
            (plan['freeRemaining'] as int) >= 0)
          plan['type'] as String: plan['freeRemaining'] as int,
    };
  }

  @override
  Future<PromotionCatalog> fetchPackages() async {
    _requirePromotionsEnabled();
    final data = await _client.get('/promotions/packages');
    if (data is! Map<String, dynamic>) {
      throw StateError('Invalid promotion packages response.');
    }
    return PromotionCatalog.fromJson(data);
  }

  @override
  Future<PromotionPurchase> purchaseProduct({
    required String productId,
    required String packageCode,
    required String requestKey,
  }) async {
    _requirePromotionsEnabled();
    final data = await _client.post(
      '/products/$productId/promotion-purchases',
      data: {'packageCode': packageCode, 'requestKey': requestKey},
    );
    if (data is! Map<String, dynamic>) {
      throw StateError('Invalid promotion purchase response.');
    }
    return PromotionPurchase.fromJson(data);
  }

  @override
  Future<PromotionPurchase> fetchPurchase(String purchaseId) async {
    _requirePromotionsEnabled();
    final data = await _client.get('/promotions/purchases/$purchaseId');
    if (data is! Map<String, dynamic>) {
      throw StateError('Invalid promotion purchase response.');
    }
    return PromotionPurchase.fromJson(data);
  }
}
