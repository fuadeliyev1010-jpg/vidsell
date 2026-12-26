import 'package:vidsell/core/network/media_url.dart';
import 'package:vidsell/models/messaging/conversation.dart';
import 'package:vidsell/models/product/product_summary.dart';
import 'package:vidsell/models/user/user.dart';

class ConversationModel extends Conversation {
  ConversationModel({
    required super.id,
    required String participantId,
    required String participantName,
    required super.lastMessage,
    required super.updatedAt,
    required super.unreadCount,
    this.lastMessageId,
    String? participantPhoneCountryCode,
    String? participantPhoneNumber,
    String? participantAvatar,
    String? listingId,
    String? listingTitle,
    String? listingImage,
    String? listingPrice,
    super.muted = false,
  }) : super(
         otherUser: User(
           id: participantId,
           fullName: participantName,
           countryCode: participantPhoneCountryCode,
           phoneNumber: participantPhoneNumber,
           avatarUrl: participantAvatar,
         ),
         product: listingId == null
             ? null
             : ProductSummary(
                 id: listingId,
                 title: listingTitle ?? '',
                 price: double.tryParse(listingPrice ?? '') ?? 0,
                 currency: '',
                 city: '',
                 imageUrl: listingImage,
               ),
       );

  final String? lastMessageId;

  factory ConversationModel.fromJson(
    Map<String, dynamic> json, {
    String? mediaOrigin,
  }) {
    final participant =
        _map(json['otherUser']) ??
        _map(json['otherParticipant']) ??
        _map(json['participant']) ??
        _map(json['seller']) ??
        const <String, dynamic>{};
    final listing =
        _map(json['product']) ??
        _map(json['listing']) ??
        const <String, dynamic>{};
    final lastMessage = _map(json['lastMessage']);
    final id = _string(json['id'] ?? json['conversationId']);
    if (id.isEmpty) throw const FormatException('Conversation ID is missing.');
    return ConversationModel(
      id: id,
      participantId: _string(
        participant['id'] ?? json['participantId'] ?? json['sellerId'],
      ),
      participantName: _string(
        participant['fullName'] ??
            participant['displayName'] ??
            participant['name'] ??
            json['participantName'] ??
            json['sellerName'],
      ),
      participantPhoneCountryCode: _string(
        _map(participant['phone'])?['countryCode'] ??
            participant['countryCode'],
      ),
      participantPhoneNumber: _string(
        _map(participant['phone'])?['phoneNumber'] ??
            participant['phoneNumber'] ??
            (participant['phone'] is String ? participant['phone'] : null),
      ),
      participantAvatar: mediaOrigin == null
          ? participant['avatarUrl'] as String?
          : resolveMediaUrl(
              participant['avatarUrl'] as String?,
              origin: mediaOrigin,
            ),
      listingId: _nullable(listing['id'] ?? json['listingId']),
      listingTitle: _nullable(listing['title'] ?? json['listingTitle']),
      listingImage: mediaOrigin == null
          ? _nullable(listing['imageUrl'] ?? json['listingImage'])
          : resolveMediaUrl(
              _nullable(listing['imageUrl'] ?? json['listingImage']),
              origin: mediaOrigin,
            ),
      listingPrice: _display(
        listing['priceLabel'] ?? listing['price'] ?? json['listingPrice'],
      ),
      lastMessage: _string(
        lastMessage?['content'] ??
            lastMessage?['text'] ??
            lastMessage?['body'] ??
            json['lastMessageText'],
      ),
      lastMessageId: _nullable(lastMessage?['id'] ?? lastMessage?['messageId']),
      updatedAt: _date(
        json['updatedAt'] ?? json['lastMessageAt'] ?? lastMessage?['createdAt'],
      ),
      unreadCount: json['unreadCount'] is num
          ? (json['unreadCount'] as num).toInt()
          : 0,
      muted: json['muted'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'participantId': participantId,
    'participantName': participantName,
    'participantAvatar': participantAvatar,
    if (otherUser.phoneDetails != null)
      'phone': otherUser.phoneDetails!.toJson(),
    'listingId': listingId,
    'listingTitle': listingTitle,
    'listingImage': listingImage,
    'listingPrice': listingPrice,
    'lastMessage': lastMessage,
    'lastMessageId': lastMessageId,
    'updatedAt': updatedAt?.toIso8601String(),
    'unreadCount': unreadCount,
  };

  ConversationModel copyWith({
    String? lastMessage,
    String? lastMessageId,
    bool clearLastMessageId = false,
    DateTime? updatedAt,
    int? unreadCount,
  }) => ConversationModel(
    id: id,
    participantId: participantId,
    participantName: participantName,
    participantPhoneCountryCode: otherUser.countryCode,
    participantPhoneNumber: otherUser.phoneNumber,
    participantAvatar: participantAvatar,
    listingId: listingId,
    listingTitle: listingTitle,
    listingImage: listingImage,
    listingPrice: listingPrice,
    lastMessage: lastMessage ?? this.lastMessage,
    lastMessageId: clearLastMessageId
        ? null
        : lastMessageId ?? this.lastMessageId,
    updatedAt: updatedAt ?? this.updatedAt,
    unreadCount: unreadCount ?? this.unreadCount,
    muted: muted,
  );

  static Map<String, dynamic>? _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : null;
  static String _string(dynamic value) => value is String ? value : '';
  static String? _nullable(dynamic value) =>
      value is String && value.isNotEmpty ? value : null;
  static String? _display(dynamic value) => value is String
      ? value
      : value is num
      ? value.toString()
      : null;
  static DateTime? _date(dynamic value) =>
      value is String ? DateTime.tryParse(value) : null;
}

List<ConversationModel> uniqueConversationThreads(
  Iterable<ConversationModel> conversations,
) {
  final seen = <(String, String?)>{};
  return conversations
      .where((conversation) {
        return seen.add((conversation.participantId, conversation.listingId));
      })
      .toList(growable: false);
}
