import '../../core/network/media_url.dart';

class BlockedUser {
  const BlockedUser({
    required this.id,
    required this.fullName,
    this.avatarUrl,
    this.blockedAt,
  });

  final String id;
  final String fullName;
  final String? avatarUrl;
  final DateTime? blockedAt;

  factory BlockedUser.fromJson(
    Map<String, dynamic> json, {
    String? mediaOrigin,
  }) => BlockedUser(
    id: '${json['id'] ?? ''}',
    fullName: '${json['fullName'] ?? ''}',
    avatarUrl: mediaOrigin == null
        ? json['avatarUrl'] as String?
        : resolveMediaUrl(json['avatarUrl'] as String?, origin: mediaOrigin),
    blockedAt: DateTime.tryParse('${json['blockedAt'] ?? ''}'),
  );
}
