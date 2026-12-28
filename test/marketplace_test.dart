import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/auth/models/auth_session.dart';
import 'package:vidsell/features/discover/models/listing_filter.dart';
import 'package:vidsell/features/discover/repositories/api_search_repository.dart';
import 'package:vidsell/features/home/repositories/api_home_repository.dart';
import 'package:vidsell/features/new_listing/repositories/api_listing_repository.dart';
import 'package:vidsell/features/new_listing/repositories/listing_repository.dart';
import 'package:vidsell/features/new_listing/repositories/api_video_repository.dart';
import 'package:vidsell/features/new_listing/repositories/video_library.dart';
import 'package:vidsell/models/enums/product_condition.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/user/user.dart';

void main() {
  late Directory directory;
  late ApiClient client;
  late Dio dio;
  late InMemorySessionStore sessions;
  late _Adapter adapter;
  VideoLibrary restart() => VideoLibrary(
    ApiVideoRepository(client),
    sessions,
    directory: () async => directory,
    environment: 'test',
  );
  const record = UploadRecord(owner: 'a', productId: 'p', title: 'Camera');
  const user = AuthSession(
    accessToken: 'test',
    refreshToken: 'refresh',
    user: User(id: 'a'),
  );
  late File file;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('vidsell-test-');
    file = await File('${directory.path}/video.mp4').writeAsBytes([1, 2, 3]);
    sessions = InMemorySessionStore();
    await sessions.write(user);
    adapter = _Adapter();
    dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = adapter;
    client = ApiClient(
      config: const AppConfig(),
      dio: dio,
      sessionStore: sessions,
    );
  });
  tearDown(() async {
    client.dispose();
    dio.close(force: true);
    await directory.delete(recursive: true);
  });

  test(
    'a pending upload survives restart, is private to its owner, and no longer needs the picker file',
    () async {
      adapter.failUpload = true;
      await expectLater(
        restart().attach(record, source: file.path),
        throwsException,
      );
      await file.delete();
      final pending = (await restart().records()).single;
      expect(pending.complete, isFalse);
      await sessions.write(user.copyWith(user: const User(id: 'b')));
      expect(await restart().records(), isEmpty);
      await expectLater(restart().attach(pending), throwsStateError);
      await sessions.write(user);
      adapter.failUpload = false;
      final completed = await restart().attach(pending);
      expect(completed.complete, isTrue);
      expect((await restart().records()).single.videoId, 'v');
      expect(
        directory
            .listSync(recursive: true)
            .where((f) => f.path.endsWith('.mp4')),
        isEmpty,
      );
      await restart().delete('v');
      expect(await restart().records(), isEmpty);
      expect(adapter.calls.last, 'DELETE /videos/v');
    },
  );
  test(
    'processing retry after restart reuses video ID and skips existing tag',
    () async {
      adapter.failStatus = true;
      await expectLater(
        restart().attach(record, source: file.path),
        throwsException,
      );
      final pending = (await restart().records()).single;
      expect(pending.videoId, 'v');
      adapter.failStatus = false;
      adapter.tagged = true;
      await restart().attach(pending);
      expect(adapter.calls, ['POST /videos', 'GET /videos/v', 'GET /videos/v']);
      expect(await file.exists(), isTrue);
    },
  );
  test('discard removes only the private upload copy', () async {
    adapter.failUpload = true;
    await expectLater(
      restart().attach(record, source: file.path),
      throwsException,
    );
    await restart().discard(record);
    expect(await restart().records(), isEmpty);
    expect(await file.exists(), isTrue);
  });
  test('tag, list and remove product tags use separate video routes', () async {
    final api = restart().api;
    await api.tagProduct('v', 'p');
    expect(await api.taggedProducts('v'), ['p']);
    await api.untagProduct('v', 'p');
    expect(adapter.calls, [
      'POST /videos/v/products/p',
      'GET /videos/v/products',
      'DELETE /videos/v/products/p',
    ]);
  });
  test(
    'edit uploads local photos once, preserves hosted URLs and updates existing product',
    () async {
      final photo = await File('${directory.path}/photo.jpg').writeAsBytes([1]);
      final product = await ApiListingRepository(client).updateListing(
        const Product(id: 'p', title: 'Old', price: 1),
        ListingEdit(
          title: 'Camera',
          description: 'Good',
          city: 'Baku',
          brand: 'Brand',
          model: 'X',
          price: 45,
          color: 'Blue',
          storage: '64',
          condition: ProductCondition.used,
          photos: ['https://cdn.test/old.jpg', photo.path],
        ),
      );
      expect(product.id, 'p');
      expect(adapter.calls, ['POST /images', 'PUT /products/p']);
      expect(adapter.body['imageUrls'], [
        'https://cdn.test/old.jpg',
        'https://cdn.test/photo.jpg',
      ]);
      expect(adapter.body['modelName'], 'X');
      expect(adapter.body['condition'], 'USED');
      expect(adapter.body.containsKey('sellerId'), isFalse);
    },
  );
  test(
    'text search includes later pages before applying filters and price sort',
    () async {
      final results = await ApiSearchRepository(client).search('camera');
      expect(results, hasLength(2));
      expect(
        const ListingFilter(
          sort: SortOption.lowestPrice,
        ).apply(results).first.id,
        '2',
      );
      expect(
        const ListingFilter(
          brand: 'Brand',
          condition: ProductCondition.used,
          maxPrice: 40,
        ).apply(results).single.id,
        '2',
      );
    },
  );
  test(
    'advanced catalog filter sends backend price, condition, attributes, city name and sort',
    () async {
      await ApiHomeRepository(client).fetchListings(
        filter: const ListingFilter(
          brand: 'Brand',
          model: 'X',
          color: 'Blue',
          storage: '64',
          cityName: 'Ankara',
          minPrice: 20,
          maxPrice: 40,
          sort: SortOption.newest,
          condition: ProductCondition.likeNew,
        ),
      );
      expect(adapter.calls, ['GET /products']);
      expect(adapter.query, containsPair('brand', 'Brand'));
      expect(adapter.query, containsPair('city', 'Ankara'));
      expect(adapter.query, containsPair('condition', 'LIKE_NEW'));
      expect(adapter.query, containsPair('sort', 'createdAt,desc'));
      expect(adapter.query, containsPair('minPrice', 20));
      expect(adapter.query, containsPair('modelName', 'X'));
    },
  );
}

class _Adapter implements HttpClientAdapter {
  bool failStatus = false, failUpload = false, tagged = false;
  final calls = <String>[];
  Map<String, dynamic> body = {}, query = {};
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    final p = options.path;
    calls.add('${options.method} $p');
    query = options.queryParameters;
    if (options.data is Map<String, dynamic>) body = options.data;
    await stream?.drain<void>();
    final page = query['page'];
    final result = switch (p) {
      '/images' => {'url': 'https://cdn.test/photo.jpg'},
      '/products/p' => {...body, 'id': 'p'},
      '/videos' || '/videos/v' => {
        'id': 'v',
        'ownerId': 'a',
        'status': 'PROCESSED',
        'productIds': [if (tagged) 'p'],
      },
      '/videos/v/products' => ['p'],
      '/videos/v/products/p' => {},
      '/products' => {'content': [], 'last': true},
      '/search' => {
        'items': [
          {
            'id': '$page',
            'title': 'Camera',
            'price': page == 1 ? 50 : 30,
            'brand': 'Brand',
            'condition': 'USED',
          },
        ],
        'page': page,
        'totalPages': 2,
        'last': page == 2,
      },
      _ => throw StateError(p),
    };
    final fail =
        (p == '/videos' && failUpload) || (p == '/videos/v' && failStatus);
    return ResponseBody.fromString(
      jsonEncode(result),
      fail ? 503 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
