import 'package:latlong2/latlong.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/page_response_parser.dart';
import 'package:vidsell/models/common/page_response.dart';
import 'package:vidsell/models/enums/product_condition.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/product/share_response.dart';

class ListingOptions {
  const ListingOptions({
    this.brands = const [],
    this.models = const [],
    this.conditions = const [
      ProductCondition.newCondition,
      ProductCondition.used,
      ProductCondition.likeNew,
      ProductCondition.forParts,
    ],
  });
  final List<String> brands, models;
  final List<ProductCondition> conditions;
}

class MarketplaceApi {
  MarketplaceApi(this._client);
  final ApiClient _client;

  Future<List<String>> _terms(String path) async {
    try {
      final raw = await _client.get('/products/$path');
      if (raw is List) {
        return raw
            .map((v) => v is Map ? v['name'] : v)
            .whereType<String>()
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }
    } catch (_) {
      // Suggestions are optional. Free text remains available offline.
    }
    return [];
  }

  Future<ListingOptions> options() async {
    final lists = await Future.wait(
      ['popular/brands', 'brands', 'popular/models', 'conditions'].map(_terms),
    );
    List<String> unique(Iterable<String> terms) {
      final seen = <String>{};
      return terms
          .where((s) => s.length <= 100 && seen.add(s.toLowerCase()))
          .toList();
    }

    final conditions = lists[3]
        .map(ProductCondition.fromCode)
        .whereType<ProductCondition>()
        .where((v) => v != ProductCondition.unknown)
        .toSet();
    return ListingOptions(
      brands: unique(lists[0].followedBy(lists[1])),
      models: unique(lists[2]),
      conditions: conditions.isEmpty
          ? const ListingOptions().conditions
          : conditions.toList(),
    );
  }

  Future<int?> responseRate(String seller) async {
    final data = await _client.get(
      '/storefronts/${Uri.encodeComponent(seller)}/response-rate',
    );
    if (data is! Map || data['messagesReceived'] == 0) return null;
    final rate = data['responseRate'];
    return rate is int && rate >= 0 && rate <= 100 ? rate : null;
  }

  Future<String> share(String id) async {
    final data = await _client.post(
      '/products/${Uri.encodeComponent(id)}/share',
    );
    if (data is! Map<String, dynamic>) throw const FormatException();
    final result = ShareResponse.fromJson(data);
    final url = Uri.tryParse(result.shareUrl);
    if (result.productId != id ||
        url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty) {
      throw const FormatException('Invalid product link');
    }
    return result.shareUrl;
  }

  Future<void> submitForReview(String id) async {
    await _client.post('/products/${Uri.encodeComponent(id)}/submit-review');
  }

  Map<String, dynamic> _area(LatLng center, int radius) {
    if (!center.latitude.isFinite ||
        !center.longitude.isFinite ||
        center.latitude.abs() > 90 ||
        center.longitude.abs() > 180 ||
        radius < 1 ||
        radius > 200) {
      throw ArgumentError('Invalid search area');
    }
    return {
      'lat': center.latitude,
      'lng': center.longitude,
      'radiusKm': radius,
    };
  }

  Future<PageResponse<Product>> nearby(
    LatLng center,
    int radius,
    int page,
  ) async {
    final data = await _client.get(
      '/products/nearby',
      queryParameters: {..._area(center, radius), 'page': page, 'size': 20},
    );
    if (data is! Map || (data['content'] is! List && data['items'] is! List)) {
      throw const FormatException('Invalid nearby page');
    }
    return parsePage(
      data,
      (json) => Product.fromJson(json, mediaOrigin: _client.mediaOrigin),
    );
  }

  Future<List<Product>> pins(LatLng center, int radius) async {
    final data = await _client.get(
      '/products/map',
      queryParameters: {..._area(center, radius), 'limit': 200},
    );
    if (data is! Map || data['pins'] is! List) {
      throw const FormatException('Invalid map');
    }
    final pins = <String, Product>{};
    for (final item
        in (data['pins'] as List).whereType<Map<String, dynamic>>()) {
      final lat = item['latitude'], lng = item['longitude'], id = item['id'];
      if (id is! String ||
          id.isEmpty ||
          lat is! num ||
          lng is! num ||
          !lat.isFinite ||
          !lng.isFinite ||
          lat.abs() > 90 ||
          lng.abs() > 180) {
        continue;
      }
      pins[id] = Product.fromJson({
        ...item,
        'thumbnailUrl': item['imageUrl'],
      }, mediaOrigin: _client.mediaOrigin);
    }
    return pins.values.toList();
  }
}
