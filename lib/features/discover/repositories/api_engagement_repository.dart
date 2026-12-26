import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/page_response_parser.dart';
import 'package:vidsell/core/network/api_response_parser.dart';
import 'package:vidsell/features/discover/models/engagement_item.dart';
import 'package:vidsell/features/discover/models/saved_search.dart';
import 'package:vidsell/features/discover/repositories/engagement_repository.dart';
import 'package:vidsell/models/common/page_response.dart';
import 'package:vidsell/models/social/comment.dart';
import 'package:vidsell/models/social/favorite.dart';
import 'package:vidsell/models/social/favorite_summary.dart';
import 'package:vidsell/models/social/blocked_user.dart';
import 'package:vidsell/models/social/like.dart';
import 'package:vidsell/models/social/report_request.dart';
import 'package:vidsell/models/social/review.dart';
import 'package:vidsell/models/social/review_page.dart';
import 'package:vidsell/models/enums/report_reason.dart';

class ApiEngagementRepository implements EngagementRepository {
  ApiEngagementRepository(this._client);

  final ApiClient _client;

  @override
  Future<List<Favorite>> fetchFavoriteModels() async {
    return _allPages(
      '/favorites',
      (json) => Favorite.fromJson(json, mediaOrigin: _client.mediaOrigin),
    );
  }

  @override
  Future<FavoriteSummary> fetchFavoriteSummary() async {
    final data = await _client.get('/favorites/summary');
    return FavoriteSummary.fromJson(parseApiObject(data));
  }

  @override
  Future<LikeResponse> setVideoLike({
    required String videoId,
    required bool liked,
  }) async {
    if (!liked) {
      await _client.delete('/videos/$videoId/like');
      final latestLikes = await fetchVideoLikes(videoId);
      return LikeResponse(
        videoId: videoId,
        liked: false,
        likeCount: latestLikes.likeCount,
      );
    }
    final data = await _client.post('/videos/$videoId/like');
    return LikeResponse.fromJson(parseApiObject(data));
  }

  @override
  Future<VideoLikePage> fetchVideoLikes(String videoId, {int page = 1}) async {
    final data = await _client.get(
      '/videos/$videoId/likes',
      queryParameters: {'page': page, 'size': 20},
    );
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid video likes response.');
    }
    return VideoLikePage.fromJson(
      data,
      requestedPage: page,
      mediaOrigin: _client.mediaOrigin,
    );
  }

  @override
  Future<PageResponse<Comment>> fetchVideoComments(
    String videoId, {
    int page = 1,
  }) async {
    final data = await _client.get(
      '/videos/$videoId/comments',
      queryParameters: {'page': page, 'size': 20},
    );
    return parsePage(
      data,
      (json) => Comment.fromJson(json, mediaOrigin: _client.mediaOrigin),
      requestedPage: page,
    );
  }

  @override
  Future<Comment> addVideoComment({
    required String videoId,
    required String content,
  }) async {
    final data = await _client.post(
      '/videos/$videoId/comments',
      data: {'content': content},
    );
    return Comment.fromJson(
      parseApiObject(data),
      mediaOrigin: _client.mediaOrigin,
    );
  }

  @override
  Future<void> deleteVideoComment(String videoId, String commentId) async {
    await _client.delete('/videos/$videoId/comments/$commentId');
  }

  @override
  Future<ReviewPage> fetchProductReviews(
    String productId, {
    int page = 1,
  }) async {
    final data = await _client.get(
      '/products/$productId/reviews',
      queryParameters: {'page': page, 'size': 20},
    );
    final pageResponse = parsePage(
      data,
      (json) => Review.fromJson(json, mediaOrigin: _client.mediaOrigin),
      requestedPage: page,
      itemKey: 'reviews',
    );
    final envelope = parseApiObject(data);
    return ReviewPage(
      averageRating: _double(envelope['averageRating']),
      reviewCount: _int(envelope['reviewCount'], pageResponse.totalElements),
      items: pageResponse.items,
    );
  }

  @override
  Future<Review> addProductReview({
    required String productId,
    required double rating,
    required String comment,
  }) async {
    if (rating < 1 || rating > 5 || rating != rating.roundToDouble()) {
      throw ArgumentError.value(
        rating,
        'rating',
        'Rating must be an integer from 1 to 5.',
      );
    }
    final data = await _client.post(
      '/products/$productId/reviews',
      data: {'rating': rating.toInt(), 'comment': comment},
    );
    return Review.fromJson(
      parseApiObject(data),
      mediaOrigin: _client.mediaOrigin,
    );
  }

  @override
  Future<void> submitListingReport({
    required String listingId,
    required ReportRequest request,
  }) async {
    await _client.post('/products/$listingId/report', data: request.toJson());
  }

  @override
  Future<List<EngagementItem>> fetchFavorites() async {
    final favorites = await fetchFavoriteModels();
    return favorites
        .map(
          (favorite) => EngagementItem(
            id: favorite.id,
            title: favorite.title,
            imageUrl: favorite.imageUrl,
            subtitle: favorite.price.toString(),
            categoryId: favorite.category?.code,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> setFavorite(
    String listingId,
    bool enabled, {
    EngagementItem? item,
  }) async {
    if (enabled) {
      await _client.post('/favorites/$listingId');
    } else {
      await _client.delete('/favorites/$listingId');
    }
  }

  @override
  Future<void> clearFavorites() async {
    for (final favorite in await fetchFavoriteModels()) {
      await setFavorite(favorite.id, false);
    }
  }

  @override
  Future<List<EngagementItem>> fetchFollowedStores() => _allPages(
    '/storefronts/following',
    (json) => EngagementItem.fromJson(json, mediaOrigin: _client.mediaOrigin),
  );

  @override
  Future<void> setFollowing(
    String storeId,
    bool enabled, {
    EngagementItem? item,
  }) async {
    if (enabled) {
      await _client.post('/storefronts/$storeId/follow');
    } else {
      await _client.delete('/storefronts/$storeId/follow');
    }
  }

  @override
  Future<void> recordStoreCall(String storeId) async {
    await _client.post('/storefronts/$storeId/call-log');
  }

  @override
  Future<void> clearFollowedStores() async {
    for (final store in await fetchFollowedStores()) {
      await setFollowing(store.id, false);
    }
  }

  @override
  Future<List<SavedSearch>> fetchSearchHistory({String? submittedQuery}) async {
    final data = await _client.get('/search/history');
    if (data is! Map || data['items'] is! List) {
      throw const FormatException('Invalid search history response.');
    }
    return (data['items'] as List)
        .cast<Map<String, dynamic>>()
        .map(SavedSearch.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> clearSearchHistory() async {
    await _client.delete('/search/history');
  }

  @override
  Future<List<SavedSearch>> fetchSavedSearches() async {
    final data = await _client.get('/search/saved');
    return parsePage(data, SavedSearch.fromJson).items;
  }

  @override
  Future<SavedSearch> saveSearch(String query) async {
    final data = await _client.post('/search/saved', data: {'query': query});
    if (data is! Map<String, dynamic>) {
      throw StateError('Invalid saved search response.');
    }
    return SavedSearch.fromJson(data);
  }

  @override
  Future<void> deleteSavedSearch(String savedSearchId) async {
    await _client.delete('/search/saved/$savedSearchId');
  }

  @override
  Future<void> clearSavedSearches() async {
    for (final search in await fetchSavedSearches()) {
      await deleteSavedSearch(search.id);
    }
  }

  @override
  Future<void> reportListing({
    required String listingId,
    required String reason,
    required String description,
  }) async {
    final reportReason = ReportReason.fromCode(reason.toUpperCase());
    if (reportReason == null || reportReason == ReportReason.unknown) {
      throw ArgumentError.value(reason, 'reason', 'Unknown report reason');
    }
    await submitListingReport(
      listingId: listingId,
      request: ReportRequest(reason: reportReason, description: description),
    );
  }

  @override
  Future<void> blockUser(String userId) async {
    await _client.post('/users/$userId/block');
  }

  @override
  Future<void> unblockUser(String userId) async {
    await _client.delete('/users/$userId/block');
  }

  @override
  Future<List<BlockedUser>> fetchBlockedUsers({int page = 1}) async {
    return _allPages(
      '/users/blocked',
      (json) => BlockedUser.fromJson(json, mediaOrigin: _client.mediaOrigin),
      firstPage: page,
    );
  }

  @override
  Future<void> reportUser({
    required String userId,
    required ReportRequest request,
  }) async {
    await _client.post('/users/$userId/report', data: request.toJson());
  }

  Future<List<T>> _allPages<T>(
    String path,
    T Function(Map<String, dynamic>) mapper, {
    int firstPage = 1,
  }) async {
    final items = <T>[];
    var page = firstPage;
    while (true) {
      final data = await _client.get(
        path,
        queryParameters: {'page': page, 'size': 20},
      );
      final response = parsePage(data, mapper, requestedPage: page);
      items.addAll(response.items);
      if (response.last) return items;
      if (page >= response.totalPages) {
        throw const FormatException('Invalid paginated API response.');
      }
      page++;
    }
  }

  static double _double(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

  static int _int(dynamic value, int fallback) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? fallback;
}
