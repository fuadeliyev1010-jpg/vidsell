import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/features/discover/repositories/api_engagement_repository.dart';
import 'package:vidsell/models/enums/report_reason.dart';
import 'package:vidsell/models/social/report_request.dart';

void main() {
  test('read and clear history never touch saved searches', () async {
    final adapter = _EngagementResponseAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = adapter;
    final client = ApiClient(config: const AppConfig(), dio: dio);
    addTearDown(() {
      client.dispose();
      dio.close(force: true);
    });
    final repo = ApiEngagementRepository(client);
    expect((await repo.fetchSearchHistory()).single.query, 'phone');
    await repo.clearSearchHistory();
    expect(adapter.requests.map((r) => (r.method, r.path)), [
      ('GET', '/search/history'),
      ('DELETE', '/search/history'),
    ]);
  });
  test(
    'loads resource IDs from signed-in favorites and followed stores',
    () async {
      final adapter = _EngagementResponseAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
      dio.httpClientAdapter = adapter;
      final client = ApiClient(
        config: const AppConfig(
          apiBaseUrl: 'https://api.example.test',
          useMockBackend: false,
        ),
        dio: dio,
      );
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });

      final repository = ApiEngagementRepository(client);
      final favorites = await repository.fetchFavorites();
      final favoriteSummary = await repository.fetchFavoriteSummary();
      final followed = await repository.fetchFollowedStores();
      final blocked = await repository.fetchBlockedUsers();
      await repository.setFavorite('listing-1', true);
      await repository.setFavorite('listing-1', false);
      await repository.setFollowing('seller-1', true);
      await repository.setFollowing('seller-1', false);
      await repository.recordStoreCall('seller-1');
      await repository.unblockUser('user-1');
      await repository.reportUser(
        userId: 'user-2',
        request: const ReportRequest(reason: ReportReason.other),
      );
      await repository.reportListing(
        listingId: 'listing-1',
        reason: 'spam',
        description: 'This is spam.',
      );
      await repository.blockUser('user-1');

      expect(favorites.single.id, 'listing-1');
      expect(favorites.single.title, 'Camera');
      expect(
        favorites.single.imageUrl,
        'https://api.example.test/uploads/products/camera.jpg',
      );
      expect(favoriteSummary.listings, 1);
      expect(favoriteSummary.searches, 2);
      expect(favoriteSummary.stores, 3);
      expect(followed.single.id, 'seller-1');
      expect(followed.single.title, 'Camera Store');
      expect(blocked.single.id, 'blocked-user-1');
      expect(
        blocked.single.avatarUrl,
        'https://api.example.test/uploads/users/blocked.png',
      );
      expect(adapter.requests.map((request) => request.path), [
        '/favorites',
        '/favorites/summary',
        '/storefronts/following',
        '/users/blocked',
        '/favorites/listing-1',
        '/favorites/listing-1',
        '/storefronts/seller-1/follow',
        '/storefronts/seller-1/follow',
        '/storefronts/seller-1/call-log',
        '/users/user-1/block',
        '/users/user-2/report',
        '/products/listing-1/report',
        '/users/user-1/block',
      ]);
      expect(adapter.requests.map((request) => request.method), [
        'GET',
        'GET',
        'GET',
        'GET',
        'POST',
        'DELETE',
        'POST',
        'DELETE',
        'POST',
        'DELETE',
        'POST',
        'POST',
        'POST',
      ]);
      expect(adapter.requests[10].data, {'reason': 'OTHER'});
    },
  );

  test(
    'maps video comments, likes, and product reviews to API contracts',
    () async {
      final adapter = _EngagementResponseAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'));
      dio.httpClientAdapter = adapter;
      final client = ApiClient(
        config: const AppConfig(
          apiBaseUrl: 'https://api.example.test/api/v1',
          useMockBackend: false,
        ),
        dio: dio,
      );
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });
      final repository = ApiEngagementRepository(client);

      final liked = await repository.setVideoLike(
        videoId: 'video-1',
        liked: true,
      );
      final comments = await repository.fetchVideoComments('video-1');
      final createdComment = await repository.addVideoComment(
        videoId: 'video-1',
        content: 'Nice video',
      );
      await repository.deleteVideoComment('video-1', 'comment-1');
      final likes = await repository.fetchVideoLikes('video-1');
      final reviews = await repository.fetchProductReviews('product-1');
      final createdReview = await repository.addProductReview(
        productId: 'product-1',
        rating: 5,
        comment: 'Great product',
      );
      final unliked = await repository.setVideoLike(
        videoId: 'video-1',
        liked: false,
      );

      expect(liked.likeCount, 2);
      expect(
        comments.items.single.authorAvatarUrl,
        'https://api.example.test/uploads/users/avatar.jpg',
      );
      expect(createdComment.id, 'comment-2');
      expect(likes.likeCount, 8);
      expect(likes.page.items.single.fullName, 'Liker');
      expect(
        likes.page.items.single.avatarUrl,
        'https://api.example.test/uploads/users/liker.jpg',
      );
      expect(reviews.averageRating, 4.5);
      expect(
        reviews.items.single.authorAvatarUrl,
        'https://api.example.test/uploads/users/reviewer.jpg',
      );
      expect(createdReview.rating, 5);
      expect(unliked.likeCount, 8);
      expect(adapter.requests.map((request) => request.method), [
        'POST',
        'GET',
        'POST',
        'DELETE',
        'GET',
        'GET',
        'POST',
        'DELETE',
        'GET',
      ]);
      expect(adapter.requests[2].data, {'content': 'Nice video'});
      expect(adapter.requests[6].data, {
        'rating': 5,
        'comment': 'Great product',
      });
      expect(adapter.requests[3].path, '/videos/video-1/comments/comment-1');
    },
  );
}

class _EngagementResponseAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = switch (options.path) {
      '/search/history' => {
        'items': [
          {'id': '1', 'query': 'phone'},
        ],
      },
      '/favorites' => {
        'items': [
          {
            'id': 'listing-1',
            'title': 'Camera',
            'price': 500,
            'currency': 'AZN',
            'imageUrl': '/uploads/products/camera.jpg',
            'sellerId': 'seller-1',
            'sellerFullName': 'Camera Store',
          },
        ],
        'page': 1,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
        'last': true,
      },
      '/favorites/summary' => {
        'listings': 1,
        'searches': 2,
        'stores': 3,
        'categories': [
          {'category': 'ELECTRONICS', 'count': 1},
        ],
      },
      '/storefronts/following' => {
        'items': [
          {
            'id': 'seller-1',
            'fullName': 'Seller',
            'store': {'id': 'store-1', 'name': 'Camera Store'},
          },
        ],
        'page': 1,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
        'last': true,
      },
      '/users/blocked' => {
        'items': [
          {
            'id': 'blocked-user-1',
            'fullName': 'Blocked User',
            'avatarUrl': '/uploads/users/blocked.png',
            'blockedAt': '2026-01-01T10:00:00Z',
          },
        ],
        'page': 1,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
        'last': true,
      },
      '/videos/video-1/like' when options.method == 'POST' => {
        'videoId': 'video-1',
        'liked': true,
        'likeCount': 2,
      },
      '/videos/video-1/comments' when options.method == 'GET' => {
        'items': [
          {
            'id': 'comment-1',
            'videoId': 'video-1',
            'authorId': 'user-1',
            'authorFullName': 'Commenter',
            'authorAvatarUrl': '/uploads/users/avatar.jpg',
            'content': 'Nice',
            'createdAt': '2026-01-01T10:00:00Z',
          },
        ],
        'page': 1,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
        'last': true,
      },
      '/videos/video-1/comments' when options.method == 'POST' => {
        'id': 'comment-2',
        'videoId': 'video-1',
        'authorId': 'user-1',
        'authorFullName': 'Commenter',
        'content': 'Nice video',
        'createdAt': '2026-01-01T10:01:00Z',
      },
      '/videos/video-1/likes' => {
        'likeCount': 8,
        'items': [
          {
            'userId': 'user-2',
            'fullName': 'Liker',
            'avatarUrl': '/uploads/users/liker.jpg',
            'likedAt': '2026-01-01T10:00:00Z',
          },
        ],
        'page': 1,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
        'last': true,
      },
      '/products/product-1/reviews' when options.method == 'GET' => {
        'averageRating': 4.5,
        'reviewCount': 1,
        'items': [
          {
            'id': 'review-1',
            'productId': 'product-1',
            'authorId': 'user-3',
            'authorFullName': 'Reviewer',
            'authorAvatarUrl': '/uploads/users/reviewer.jpg',
            'rating': 4,
            'comment': 'Good',
            'createdAt': '2026-01-01T10:00:00Z',
          },
        ],
        'page': 1,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
        'last': true,
      },
      '/products/product-1/reviews' when options.method == 'POST' => {
        'id': 'review-2',
        'productId': 'product-1',
        'authorId': 'user-1',
        'authorFullName': 'Reviewer',
        'rating': 5,
        'comment': 'Great product',
        'createdAt': '2026-01-01T10:02:00Z',
      },
      _ => <String, dynamic>{},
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
