import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/features/discover/repositories/api_catalog_repository.dart';
import 'package:vidsell/features/discover/repositories/city_repository.dart';

void main() {
  test('categories use the product catalog endpoint', () async {
    final adapter = _SubcategoryAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api'));
    dio.httpClientAdapter = adapter;
    final client = ApiClient(
      config: const AppConfig(
        apiBaseUrl: 'https://api.example.test/api',
        useMockBackend: false,
      ),
      dio: dio,
    );
    addTearDown(() {
      client.dispose();
      dio.close(force: true);
    });

    final categories = await ApiSubcategoryRepository(client).fetchCategories();
    expect(categories, ['ELECTRONICS', 'TRANSPORT']);
    expect(adapter.requests.map((request) => request.path), [
      '/products/categories',
    ]);
  });

  test('city selector uses all 81 Turkish provinces', () async {
    final cities = await const TurkishCityRepository().fetchCities();

    expect(cities, hasLength(81));
    expect(cities.map((city) => city.id).toSet(), hasLength(81));
    expect(cities.first.name, 'Adana');
    expect(cities.last.name, 'Zonguldak');
    expect(cities.any((city) => city.name == 'İstanbul'), isTrue);
    expect(cities.any((city) => city.name == 'Bakı'), isFalse);
  });

  test(
    'subcategory repository uses documented codes and localized labels',
    () async {
      final adapter = _SubcategoryAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api'));
      dio.httpClientAdapter = adapter;
      final client = ApiClient(
        config: const AppConfig(
          apiBaseUrl: 'https://api.example.test/api',
          useMockBackend: false,
        ),
        dio: dio,
      );
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });

      final subcategories = await ApiSubcategoryRepository(
        client,
      ).fetchForCategory('electronics');

      expect(subcategories.map((subcategory) => subcategory.id), [
        'PHONES',
        'COMPUTERS',
        'TABLETS',
        'TV_AUDIO',
        'ACCESSORIES',
      ]);
      expect(subcategories.map((subcategory) => subcategory.label), [
        'Telefonlar',
        'Bilgisayarlar',
        'TABLETS',
        'TV_AUDIO',
        'ACCESSORIES',
      ]);
      expect(adapter.requests.map((request) => request.path), [
        '/products/subcategory-options',
        '/products/subcategories',
        '/i18n/enums',
      ]);
      expect(adapter.requests.first.queryParameters, {
        'category': 'ELECTRONICS',
      });
      expect(
        adapter.requests.every(
          (request) => request.headers['X-App-Language'] == 'tr',
        ),
        isTrue,
      );
    },
  );
}

class _SubcategoryAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.path == '/products/subcategory-options') {
      return ResponseBody.fromString('{}', 404);
    }
    final body = switch (options.path) {
      '/products/categories' => ['ELECTRONICS', 'TRANSPORT'],
      '/products/cities' => ['Baku', 'Ganja'],
      '/products/subcategories' => _liveSubcategoryValues,
      '/i18n/enums' => {
        'language': 'tr',
        'groups': {
          'productSubcategory': [
            {'value': 'PHONES', 'label': 'Phones', 'labelTr': 'Telefonlar'},
            {
              'value': 'COMPUTERS',
              'label': 'Computers',
              'labelTr': 'Bilgisayarlar',
            },
          ],
        },
      },
      _ => throw StateError('Unexpected API route: ${options.path}'),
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

const _liveSubcategoryValues = [
  'PHONES',
  'COMPUTERS',
  'TABLETS',
  'TV_AUDIO',
  'ACCESSORIES',
  'CARS',
  'MOTORCYCLES',
  'BICYCLES',
  'SPARE_PARTS',
  'APARTMENTS',
  'HOUSES',
  'LANDS',
  'COMMERCIAL',
  'REFRIGERATORS',
  'WASHING_MACHINES',
  'AIR_CONDITIONERS',
  'KITCHEN_APPLIANCES',
  'WEDDING',
  'CEREMONY',
  'NATIONAL_CLOTHING',
  'PERFUME',
  'SKINCARE',
  'MAKEUP',
  'HAIRCARE',
];
