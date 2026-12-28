import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/features/discover/models/store_draft.dart';
import 'package:vidsell/features/discover/repositories/api_business_repository.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/models/store/public_store_profile.dart';

void main() {
  test(
    'directory loads each page and routes by seller ID, not store ID',
    () async {
      final adapter = _StoreResponseAdapter();
      final (client, dio) = _createClient(adapter);
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });

      final stores = await ApiBusinessRepository(client).fetchPublicStores();
      expect(stores.map((s) => s.id), ['seller-1', 'seller-2']);
      expect(stores.last.name, 'Shop 2');
      expect(adapter.requests, hasLength(2));
    },
  );

  test('store application and profile edits send documented fields', () async {
    final adapter = _StoreResponseAdapter();
    final (client, dio) = _createClient(adapter);
    addTearDown(() {
      client.dispose();
      dio.close(force: true);
    });
    final repository = ApiBusinessRepository(client);
    const draft = StoreDraft(
      phoneNumber: '+994501234567',
      storeName: 'Test Store',
      storeTitle: 'Local business title',
      slogan: 'Mock-only slogan',
      description: 'Store description',
      categoryNames: ['Elektronik', 'Araçlar'],
      city: 'Baku',
      address: 'Central district',
      logoPath: 'https://cdn.example.test/logo.png',
      bannerPath: 'https://cdn.example.test/banner.png',
      alwaysOpen: false,
      openDays: ['Monday'],
      openingTime: '09:00',
      closingTime: '18:00',
      email: 'mock@example.test',
      mainPhone: '+994501111111',
      additionalPhones: ['+994502222222'],
      shortNumber: '1234',
      latitude: 40.4093,
      longitude: 49.8671,
    );

    final created = await repository.createStoreApplication(draft);
    expect(created.status, 'APPLICATION');
    final application = adapter.requests[0];
    expect(application.method, 'POST');
    expect(application.path, '/storefronts/me/application');
    expect(application.data, {
      'name': 'Test Store',
      'category': 'ELECTRONICS',
      'logoUrl': 'https://cdn.example.test/logo.png',
      'bannerUrl': 'https://cdn.example.test/banner.png',
      'description': 'Store description',
      'city': 'Baku',
      'address': 'Central district',
      'contactEmail': 'mock@example.test',
      'phoneNumbers': [
        {'countryCode': '+994', 'phoneNumber': '501111111'},
        {'countryCode': '+994', 'phoneNumber': '502222222'},
      ],
      'shortNumber': '1234',
      'categories': ['ELECTRONICS', 'TRANSPORT'],
      'open24Hours': false,
      'latitude': 40.4093,
      'longitude': 49.8671,
      'workingHours': [
        {'day': 'Monday', 'opens': '09:00', 'closes': '18:00'},
      ],
    });

    final update = adapter.requests[1];
    expect(update.method, 'PUT');
    expect(update.path, '/storefronts/me');
    expect(update.data, {
      'name': 'Test Store',
      'category': 'ELECTRONICS',
      'categories': ['ELECTRONICS', 'TRANSPORT'],
      'slogan': 'Mock-only slogan',
      'description': 'Store description',
      'logoUrl': 'https://cdn.example.test/logo.png',
      'bannerUrl': 'https://cdn.example.test/banner.png',
      'city': 'Baku',
      'address': 'Central district',
      'contactEmail': 'mock@example.test',
      'phoneNumbers': [
        {'countryCode': '+994', 'phoneNumber': '501111111'},
        {'countryCode': '+994', 'phoneNumber': '502222222'},
      ],
      'shortNumber': '1234',
      'open24Hours': false,
      'workingHours': [
        {'day': 'Monday', 'opens': '09:00', 'closes': '18:00'},
      ],
      'latitude': 40.4093,
      'longitude': 49.8671,
    });
    expect(repository.currentDraft?.storeTitle, 'Local business title');
    expect(repository.currentDraft?.categoryNames, isEmpty);
    expect(repository.currentDraft?.email, isEmpty);
    expect(repository.currentDraft?.additionalPhones, isEmpty);

    await repository.updateMyStore(draft);
    final profileUpdate = adapter.requests[2];
    expect(profileUpdate.method, 'PUT');
    expect(profileUpdate.path, '/storefronts/me');
    expect(profileUpdate.data, {
      'name': 'Test Store',
      'category': 'ELECTRONICS',
      'categories': ['ELECTRONICS', 'TRANSPORT'],
      'slogan': 'Mock-only slogan',
      'logoUrl': 'https://cdn.example.test/logo.png',
      'bannerUrl': 'https://cdn.example.test/banner.png',
      'description': 'Store description',
      'city': 'Baku',
      'address': 'Central district',
      'contactEmail': 'mock@example.test',
      'phoneNumbers': [
        {'countryCode': '+994', 'phoneNumber': '501111111'},
        {'countryCode': '+994', 'phoneNumber': '502222222'},
      ],
      'shortNumber': '1234',
      'open24Hours': false,
      'workingHours': [
        {'day': 'Monday', 'opens': '09:00', 'closes': '18:00'},
      ],
      'latitude': 40.4093,
      'longitude': 49.8671,
    });
  });

  test('uses documented owner status and statistics endpoints', () async {
    final adapter = _StoreResponseAdapter(emptyMutationResponses: true);
    final (client, dio) = _createClient(adapter);
    addTearDown(() {
      client.dispose();
      dio.close(force: true);
    });
    final repository = ApiBusinessRepository(client);

    expect((await repository.deactivateMyStore()).status, 'INACTIVE');
    expect(adapter.requests[0].path, '/storefronts/me/deactivate');
    expect(adapter.requests[1].path, '/storefronts/me');
    expect((await repository.reactivateMyStore()).status, 'ACTIVE');
    expect(adapter.requests[2].path, '/storefronts/me/reactivate');
    expect(adapter.requests[3].path, '/storefronts/me');
    final stats = await repository.fetchMyStoreStatistics(range: '30d');
    expect(adapter.requests[4].path, '/storefronts/me/statistics');
    expect(adapter.requests[4].queryParameters['range'], '30d');
    expect(stats.views, 12);
    expect(stats.listings, 3);
    expect(stats.followers, 5);
  });

  test(
    'retains the draft and retries only the details PUT after partial success',
    () async {
      final adapter = _StoreResponseAdapter(failUpdateOnce: true);
      final (client, dio) = _createClient(adapter);
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });
      final repository = ApiBusinessRepository(client);
      const draft = StoreDraft(
        phoneNumber: '+994501234567',
        storeName: 'Test Store',
        slogan: 'Store slogan',
        description: 'Store details',
        categoryNames: ['Elektronik', 'Araçlar'],
        logoPath: '/private/local-logo.png',
        bannerPath: '/private/local-banner.png',
        email: 'local@example.test',
        additionalPhones: ['+994502222222'],
        shortNumber: '4040',
      );

      await expectLater(
        repository.createStoreApplication(draft),
        throwsA(
          isA<StoreApplicationDetailsUpdateException>()
              .having(
                (error) => error.store.status,
                'store status',
                'APPLICATION',
              )
              .having((error) => error.cause.statusCode, 'HTTP status', 400)
              .having(
                (error) => error.cause.code,
                'API code',
                'VALIDATION_FAILED',
              ),
        ),
      );
      expect(repository.currentDraft?.categoryNames, ['Elektronik', 'Araçlar']);
      expect(repository.currentDraft?.email, 'local@example.test');
      expect(repository.currentDraft?.additionalPhones, ['+994502222222']);
      expect(
        (adapter.requests[0].data as Map<String, dynamic>).containsKey(
          'logoUrl',
        ),
        isFalse,
      );
      expect(
        (adapter.requests[1].data as Map<String, dynamic>).containsKey(
          'bannerUrl',
        ),
        isFalse,
      );

      final retried = await repository.createStoreApplication(draft);
      expect(retried.status, 'APPLICATION');
      expect(repository.currentDraft?.storeTitle, isEmpty);
      expect(repository.currentDraft?.city, isEmpty);
      expect(repository.currentDraft?.email, isEmpty);
      expect(
        adapter.requests.where(
          (request) => request.path == '/storefronts/me/application',
        ),
        hasLength(1),
      );
      expect(
        adapter.requests.where(
          (request) =>
              request.path == '/storefronts/me' && request.method == 'PUT',
        ),
        hasLength(2),
      );
    },
  );

  test(
    'returns a localized-error-ready conflict for duplicate applications',
    () async {
      final adapter = _StoreResponseAdapter(failApplication: true);
      final (client, dio) = _createClient(adapter);
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });
      final repository = ApiBusinessRepository(client);

      await expectLater(
        repository.createStoreApplication(
          const StoreDraft(
            phoneNumber: '+994501234567',
            storeName: 'Duplicate',
            categoryNames: ['Elektronik'],
            slogan: 'Slogan',
            description: 'Details',
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'HTTP status', 409)
              .having(
                (error) => error.code,
                'API code',
                'STORE_APPLICATION_EXISTS',
              ),
        ),
      );
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.path, '/storefronts/me/application');
    },
  );

  test('treats a 404 for the current storefront as no store yet', () async {
    final adapter = _StoreResponseAdapter(notFound: true);
    final (client, dio) = _createClient(adapter);
    addTearDown(() {
      client.dispose();
      dio.close(force: true);
    });

    expect(await ApiBusinessRepository(client).fetchMyStore(), isNull);
    expect(adapter.requests.single.path, '/storefronts/me');
  });

  test('loads extended contact fields from the owner store response', () async {
    final adapter = _StoreResponseAdapter();
    final (client, dio) = _createClient(adapter);
    addTearDown(() {
      client.dispose();
      dio.close(force: true);
    });

    final store = await ApiBusinessRepository(client).fetchMyStore();

    expect(store?.city, 'Baku');
    expect(store?.address, 'Central district');
    expect(store?.contactEmail, 'store@example.test');
    expect(store?.phoneNumbers.single.fullNumber, '+994501111111');
    expect(store?.shortNumber, '1234');
    expect(store?.categories, ['ELECTRONICS', 'TRANSPORT']);
    expect(store?.slogan, 'Store slogan');
    expect(adapter.requests.single.path, '/storefronts/me');
  });

  test(
    'parses the public seller-profile response and uses 1-based product pages',
    () async {
      final adapter = _StoreResponseAdapter();
      final (client, dio) = _createClient(adapter);
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });
      final repository = ApiBusinessRepository(client);

      final store = await repository.fetchPublicStore('seller-2');
      expect(store?.fullName, 'Həsən Məmmədov');
      expect(store?.avatarUrl, 'https://example.test/avatar.png');
      expect(store?.storeName, 'Demo store name');
      expect(store?.storeStatus, 'ACTIVE');
      expect(store?.category, 'ELECTRONICS');
      expect(store?.categories, ['ELECTRONICS', 'TRANSPORT']);
      expect(store?.city, 'Baku');
      expect(store?.address, 'Central district');
      expect(store?.contactEmail, 'store@example.test');
      expect(store?.phoneNumbers.single.fullNumber, '+994501111111');
      expect(store?.shortNumber, '1234');
      expect(store?.isOpen, isNull);
      expect(store?.products, 48);
      expect(store?.views, 24561);
      expect(store?.followers, 71);
      expect(
        await repository.fetchPublicStoreProducts('seller-2', page: 2),
        isEmpty,
      );
      expect(adapter.requests[1].queryParameters, {'page': 2});
      expect(adapter.requests[0].path, '/storefronts/seller-2');
      expect(adapter.requests[1].path, '/storefronts/seller-2/products');
      final productPage = await repository.fetchPublicStoreProductPage(
        'seller-2',
      );
      expect(productPage.items, isEmpty);
      expect(adapter.requests[2].queryParameters, {'page': 1, 'size': 20});
      expect(adapter.requests[2].path, '/storefronts/seller-2/products');
    },
  );

  test(
    'treats STORE_NOT_FOUND as a normal individual seller profile',
    () async {
      final adapter = _StoreResponseAdapter(
        notFound: true,
        notFoundCode: 'STORE_NOT_FOUND',
      );
      final (client, dio) = _createClient(adapter);
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });

      expect(
        await ApiBusinessRepository(client).fetchPublicStore('seller-2'),
        isNull,
      );
      expect(adapter.requests.single.path, '/storefronts/seller-2');
    },
  );

  test('parses only populated storefront fields and nullable stats', () async {
    final profile = PublicStoreProfile.fromJson({
      'id': 'seller-2',
      'fullName': 'Real Seller',
      'store': {
        'name': 'Real Store',
        'category': 'ELECTRONICS',
        'categories': ['ELECTRONICS', 'TRANSPORT'],
        'status': 'ACTIVE',
        'city': 'Baku',
        'address': 'Central district',
        'contactEmail': 'store@example.test',
        'slogan': 'Store slogan',
        'phoneNumbers': [
          {'countryCode': '+994', 'phoneNumber': '501111111'},
        ],
        'shortNumber': '1234',
      },
      'stats': {'products': 3},
    });

    expect(profile.fullName, 'Real Seller');
    expect(profile.storeName, 'Real Store');
    expect(profile.category, 'ELECTRONICS');
    expect(profile.storeStatus, 'ACTIVE');
    expect(profile.products, 3);
    expect(profile.views, isNull);
    expect(profile.followers, isNull);
    expect(profile.description, isNull);
    expect(profile.workingHours, isEmpty);
    expect(profile.phoneNumbers.single.fullNumber, '+994501111111');
    expect(profile.contactEmail, 'store@example.test');
    expect(profile.shortNumber, '1234');
  });
}

(ApiClient, Dio) _createClient(_StoreResponseAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
  dio.httpClientAdapter = adapter;
  final client = ApiClient(
    config: const AppConfig(
      apiBaseUrl: 'https://api.example.test',
      useMockBackend: false,
    ),
    dio: dio,
  );
  return (client, dio);
}

class _StoreResponseAdapter implements HttpClientAdapter {
  _StoreResponseAdapter({
    this.notFound = false,
    this.emptyMutationResponses = false,
    this.notFoundCode,
    this.failUpdateOnce = false,
    this.failApplication = false,
  });

  final bool notFound;
  final bool emptyMutationResponses;
  final String? notFoundCode;
  final bool failUpdateOnce;
  final bool failApplication;
  bool _updateFailed = false;
  final List<RequestOptions> requests = [];
  String _status = 'APPLICATION';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.path == '/storefronts') {
      final page = options.queryParameters['page'];
      return ResponseBody.fromString(
        jsonEncode({
          'items': [
            {
              'sellerId': 'seller-$page',
              'store': {'id': 'store', 'name': 'Shop $page'},
            },
          ],
          'page': page,
          'totalPages': 2,
          'last': page == 2,
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (failApplication &&
        options.method == 'POST' &&
        options.path.endsWith('/application')) {
      return ResponseBody.fromString(
        jsonEncode({
          'message': 'A store application already exists.',
          'code': 'STORE_APPLICATION_EXISTS',
        }),
        409,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (failUpdateOnce &&
        !_updateFailed &&
        options.method == 'PUT' &&
        options.path == '/storefronts/me') {
      _updateFailed = true;
      return ResponseBody.fromString(
        jsonEncode({
          'message': 'Invalid store details.',
          'code': 'VALIDATION_FAILED',
        }),
        400,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (notFound) {
      return ResponseBody.fromString(
        jsonEncode({
          'message': 'No store',
          if (notFoundCode != null) 'code': notFoundCode,
        }),
        404,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    if (options.path.endsWith('/deactivate')) _status = 'INACTIVE';
    if (options.path.endsWith('/reactivate')) _status = 'ACTIVE';
    if (emptyMutationResponses &&
        options.method == 'POST' &&
        (options.path.endsWith('/deactivate') ||
            options.path.endsWith('/reactivate'))) {
      return ResponseBody.fromString(
        '',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    final body = options.path.endsWith('/statistics')
        ? {'views': 12, 'listings': 3, 'followers': 5}
        : options.path.endsWith('/seller-2')
        ? {
            'id': 'seller-2',
            'fullName': 'Həsən Məmmədov',
            'avatarUrl': 'https://example.test/avatar.png',
            'createdAt': '2026-01-15T10:00:00Z',
            'store': {
              'id': 'store-2',
              'name': 'Demo store name',
              'category': 'ELECTRONICS',
              'categories': ['ELECTRONICS', 'TRANSPORT'],
              'status': 'ACTIVE',
              'city': 'Baku',
              'address': 'Central district',
              'contactEmail': 'store@example.test',
              'phoneNumbers': [
                {'countryCode': '+994', 'phoneNumber': '501111111'},
              ],
              'shortNumber': '1234',
            },
            'stats': {'products': 48, 'views': 24561, 'followers': 71},
          }
        : options.path.endsWith('/products')
        ? {
            'items': [],
            'page': (options.queryParameters['page'] as int? ?? 1) - 1,
            'size': 20,
            'totalElements': 0,
            'totalPages': 0,
            'last': true,
          }
        : {
            'id': 'store-1',
            'name': 'Test Store',
            'category': 'Electronics',
            'categories': ['ELECTRONICS', 'TRANSPORT'],
            'slogan': 'Store slogan',
            'city': 'Baku',
            'address': 'Central district',
            'contactEmail': 'store@example.test',
            'phoneNumbers': [
              {'countryCode': '+994', 'phoneNumber': '501111111'},
            ],
            'shortNumber': '1234',
            'description': 'Store description',
            'phone': '+994501111111',
            'workingHours': [
              {'day': 'MONDAY', 'opens': '09:00', 'closes': '18:00'},
            ],
            'open24Hours': false,
            'status': _status,
            'isOpen': false,
          };
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
