import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/page_response_parser.dart';
import 'package:vidsell/core/network/api_response_parser.dart';
import 'package:vidsell/features/messages/model/chat_message_model.dart';
import 'package:vidsell/features/messages/model/conversation_model.dart';
import 'package:vidsell/features/messages/model/notification_item_model.dart';
import 'package:vidsell/features/messages/repositories/messaging_repository.dart';

class ApiMessagingRepository implements MessagingRepository {
  ApiMessagingRepository(this._client);

  final ApiClient _client;

  @override
  Future<List<ConversationModel>> fetchConversations() async {
    final items = <ConversationModel>[];
    var page = 1;
    while (true) {
      final data = await _client.get(
        '/conversations',
        queryParameters: {'page': page, 'size': 10},
      );
      final response = parsePage(
        data,
        (json) =>
            ConversationModel.fromJson(json, mediaOrigin: _client.mediaOrigin),
        itemKey: 'conversations',
        requestedPage: page,
      );
      items.addAll(response.items);
      if (response.last) return items;
      if (page >= response.totalPages) {
        throw const FormatException('Invalid conversation page response.');
      }
      page++;
    }
  }

  @override
  Future<ConversationModel> createConversation({
    required String recipientId,
    required String? productId,
    required String content,
    required String participantName,
    String? participantAvatar,
    String? listingTitle,
    String? listingImage,
    String? listingPrice,
  }) async {
    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty || trimmedContent.runes.length > 2000) {
      throw ArgumentError.value(
        content,
        'content',
        'Message content must be between 1 and 2000 characters.',
      );
    }
    final data = await _client.post(
      '/conversations',
      data: {
        'recipientId': recipientId,
        'productId': ?productId,
        'content': trimmedContent,
      },
    );
    return ConversationModel.fromJson(
      _object(data, 'conversation'),
      mediaOrigin: _client.mediaOrigin,
    );
  }

  @override
  Future<List<ChatMessageModel>> fetchMessages(String conversationId) async {
    final items = <ChatMessageModel>[];
    var page = 1;
    while (true) {
      final data = await _client.get(
        '/conversations/$conversationId/messages',
        queryParameters: {'page': page, 'size': 30},
      );
      final response = parsePage(
        data,
        (item) => ChatMessageModel.fromJson(
          item,
          defaultConversationId: conversationId,
          mediaOrigin: _client.mediaOrigin,
        ),
        itemKey: 'messages',
        requestedPage: page,
      );
      items.addAll(response.items);
      if (response.last) return items;
      if (page >= response.totalPages) {
        throw const FormatException('Invalid message page response.');
      }
      page++;
    }
  }

  @override
  Future<void> markConversationRead(String conversationId) async {
    await _client.patch('/conversations/$conversationId/read');
  }

  @override
  Future<void> setConversationMuted(String conversationId, bool muted) async {
    if (muted) {
      await _client.post('/conversations/$conversationId/mute');
    } else {
      await _client.delete('/conversations/$conversationId/mute');
    }
  }

  @override
  Future<ChatMessageModel> sendMessage(
    String conversationId,
    String text,
  ) async {
    final content = text.trim();
    if (content.isEmpty || content.runes.length > 2000) {
      throw ArgumentError.value(
        text,
        'content',
        'Message content must be between 1 and 2000 characters.',
      );
    }
    final data = await _client.post(
      '/conversations/$conversationId/messages',
      data: {'content': content},
    );
    return ChatMessageModel.fromJson(
      _object(data, 'message'),
      defaultConversationId: conversationId,
      mediaOrigin: _client.mediaOrigin,
    ).copyWith(isMe: true);
  }

  @override
  Future<void> deleteConversations(List<String> conversationIds) async {
    for (final id in conversationIds) {
      await _client.delete('/conversations/$id');
    }
  }

  @override
  Future<void> deleteMessages(
    String conversationId,
    List<String> messageIds,
  ) async {
    for (final messageId in messageIds) {
      await _client.delete(
        '/conversations/$conversationId/messages/$messageId',
      );
    }
  }

  @override
  Future<void> clearMessages(String conversationId) async {
    // TODO(api): The backend has no clear-chat endpoint.
    throw UnsupportedError(
      'Clearing messages is not available in the backend API.',
    );
  }

  @override
  Future<List<NotificationItemModel>> fetchNotifications() async {
    final items = <NotificationItemModel>[];
    var page = 1;
    while (true) {
      final data = await _client.get(
        '/notifications',
        queryParameters: {'page': page, 'size': 20},
      );
      final response = parsePage(
        data,
        NotificationItemModel.fromJson,
        itemKey: 'notifications',
        requestedPage: page,
      );
      items.addAll(response.items);
      if (response.last) return items;
      if (page >= response.totalPages) {
        throw const FormatException('Invalid notification page response.');
      }
      page++;
    }
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    await _client.patch('/notifications/$notificationId/read');
  }

  @override
  Future<void> markAllNotificationsRead() async {
    await _client.patch('/notifications/read-all');
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    await _client.delete('/notifications/$notificationId');
  }

  Map<String, dynamic> _object(dynamic data, String name) {
    return parseApiObject(data, objectKey: name);
  }
}
