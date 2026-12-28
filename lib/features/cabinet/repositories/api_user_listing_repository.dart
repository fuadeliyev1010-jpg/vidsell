import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/page_response_parser.dart';
import 'package:vidsell/features/cabinet/repositories/user_listing_repository.dart';
import 'package:vidsell/models/enums/product_status.dart';
import 'package:vidsell/models/product/product.dart';

class ApiUserListingRepository implements UserListingRepository {
  ApiUserListingRepository(this._client);

  final ApiClient _client;

  @override
  Future<List<Product>> fetchMyListings({ProductStatus? status}) async {
    final items = <Product>[];
    for (var page = 0; ; page++) {
      final data = await _client.get(
        '/products/me',
        queryParameters: {
          if (status != null) 'status': status.code,
          if (page > 0) 'page': page,
        },
      );
      final response = parsePage(
        data,
        (json) => Product.fromJson(json, mediaOrigin: _client.mediaOrigin),
      );
      items.addAll(response.items);
      if (response.last || page + 1 >= response.totalPages) return items;
    }
  }

  @override
  Future<void> activateListing(String listingId) async {
    await _client.post('/products/$listingId/activate');
  }

  @override
  Future<void> deactivateListing(String listingId) async {
    await _client.post('/products/$listingId/deactivate');
  }

  @override
  Future<void> markListingSold(String listingId) async {
    await _client.post('/products/$listingId/sold');
  }

  @override
  Future<void> deleteListing(String listingId) async {
    await _client.delete('/products/$listingId');
  }
}
