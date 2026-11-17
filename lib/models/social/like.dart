import '../../core/network/media_url.dart';
import '../common/page_response.dart';

class LikeResponse {
  const LikeResponse({
    required this.videoId,
    required this.liked,
    required this.likeCount,
  });

  final String videoId;
  final bool liked;
  final int likeCount;

  factory LikeResponse.fromJson(Map<String, dynamic> json) => LikeResponse(
    videoId: '${json['videoId'] ?? json['id'] ?? ''}',
    liked: json['liked'] == true || json['isLiked'] == true,
    likeCount: json['likeCount'] is num
        ? (json['likeCount'] as num).toInt()
        : 0,
  );
}

class LikeUser {
  const LikeUser({required this.id, required this.fullName, this.avatarUrl});

  final String id;
  final String fullName;
  final String? avatarUrl;

  factory LikeUser.fromJson(Map<String, dynamic> json, {String? mediaOrigin}) =>
      LikeUser(
        id: '${json['id'] ?? json['userId'] ?? ''}',
        fullName: '${json['fullName'] ?? json['name'] ?? ''}',
        avatarUrl: mediaOrigin == null
            ? json['avatarUrl'] as String?
            : resolveMediaUrl(
                json['avatarUrl'] as String?,
                origin: mediaOrigin,
              ),
      );
}

class VideoLikePage {
  const VideoLikePage({required this.likeCount, required this.page});

  final int likeCount;
  final PageResponse<LikeUser> page;

  factory VideoLikePage.fromJson(
    Map<String, dynamic> json, {
    required int requestedPage,
    String? mediaOrigin,
  }) {
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    final page = PageResponse<LikeUser>.fromData(
      data,
      (item) => LikeUser.fromJson(item, mediaOrigin: mediaOrigin),
      itemKey: 'items',
      requestedPage: requestedPage,
    );
    return VideoLikePage(
      likeCount: data['likeCount'] is num
          ? (data['likeCount'] as num).toInt()
          : page.totalElements,
      page: page,
    );
  }
}
