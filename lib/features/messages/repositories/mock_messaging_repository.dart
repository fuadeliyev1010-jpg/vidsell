import 'package:vidsell/features/messages/model/chat_message_model.dart';
import 'package:vidsell/features/messages/model/conversation_model.dart';
import 'package:vidsell/features/messages/model/notification_item_model.dart';
import 'package:vidsell/features/messages/repositories/messaging_repository.dart';

class MockMessagingRepository implements MessagingRepository {
  MockMessagingRepository._();

  static final instance = MockMessagingRepository._();

  final Map<String, ConversationModel> _conversations = {};
  final Map<String, List<ChatMessageModel>> _messages = {};
  final Map<String, NotificationItemModel> _notifications = {};
  int _nextId = 1;

  @override
  Future<List<ConversationModel>> fetchConversations() async {
    final conversations = _conversations.values.toList()
      ..sort((a, b) {
        final bDate = b.updatedAt;
        final aDate = a.updatedAt;
        if (bDate == null) return aDate == null ? 0 : -1;
        if (aDate == null) return 1;
        return bDate.compareTo(aDate);
      });
    return conversations;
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

    final id = 'mock-conversation-${_nextId++}';
    final conversation = ConversationModel(
      id: id,
      participantId: recipientId,
      participantName: participantName,
      participantAvatar: participantAvatar,
      listingId: productId,
      listingTitle: listingTitle,
      listingImage: listingImage,
      listingPrice: listingPrice,
      lastMessage: trimmedContent,
      updatedAt: DateTime.now(),
      unreadCount: 0,
    );
    final message = ChatMessageModel(
      id: 'mock-message-${_nextId++}',
      conversationId: id,
      text: trimmedContent,
      createdAt: conversation.updatedAt,
      isMe: true,
    );
    _conversations[id] = conversation;
    _messages[id] = [message];
    return conversation;
  }

  @override
  Future<List<ChatMessageModel>> fetchMessages(String conversationId) async {
    _requireConversation(conversationId);
    return List.unmodifiable(_messages[conversationId]!);
  }

  @override
  Future<void> markConversationRead(String conversationId) async {
    final conversation = _requireConversation(conversationId);
    _conversations[conversationId] = _copyConversation(
      conversation,
      unreadCount: 0,
    );
  }

  @override
  Future<void> setConversationMuted(String conversationId, bool muted) async {
    final conversation = _requireConversation(conversationId);
    _conversations[conversationId] = _copyConversation(
      conversation,
      muted: muted,
    );
  }

  @override
  Future<ChatMessageModel> sendMessage(
    String conversationId,
    String text,
  ) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty || trimmedText.runes.length > 2000) {
      throw ArgumentError.value(
        text,
        'text',
        'Message content must be between 1 and 2000 characters.',
      );
    }
    final conversation = _requireConversation(conversationId);
    final message = ChatMessageModel(
      id: 'mock-message-${_nextId++}',
      conversationId: conversationId,
      text: trimmedText,
      createdAt: DateTime.now(),
      isMe: true,
    );
    _messages[conversationId]!.add(message);
    _conversations[conversationId] = _copyConversation(
      conversation,
      lastMessage: trimmedText,
      updatedAt: message.createdAt,
    );
    return message;
  }

  @override
  Future<void> deleteConversations(List<String> conversationIds) async {
    for (final id in conversationIds) {
      _conversations.remove(id);
      _messages.remove(id);
    }
  }

  @override
  Future<void> deleteMessages(
    String conversationId,
    List<String> messageIds,
  ) async {
    final conversation = _requireConversation(conversationId);
    final messages = _messages[conversationId]!;
    messages.removeWhere((message) => messageIds.contains(message.id));
    final latestMessage = messages.isEmpty ? null : messages.last;
    _conversations[conversationId] = _copyConversation(
      conversation,
      lastMessage: latestMessage?.text ?? '',
      updatedAt: latestMessage?.createdAt,
    );
  }

  @override
  Future<void> clearMessages(String conversationId) async {
    final conversation = _requireConversation(conversationId);
    _messages[conversationId]!.clear();
    _conversations[conversationId] = _copyConversation(
      conversation,
      lastMessage: '',
    );
  }

  @override
  Future<List<NotificationItemModel>> fetchNotifications() async =>
      List.unmodifiable(_notifications.values);

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final notification = _notifications[notificationId];
    if (notification == null) {
      throw StateError('Notification $notificationId was not found.');
    }
    _notifications[notificationId] = notification.copyWith(isRead: true);
  }

  @override
  Future<void> markAllNotificationsRead() async {
    for (final entry in _notifications.entries.toList()) {
      _notifications[entry.key] = entry.value.copyWith(isRead: true);
    }
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    _notifications.remove(notificationId);
  }

  ConversationModel _requireConversation(String id) {
    final conversation = _conversations[id];
    if (conversation == null) {
      throw StateError('Conversation $id was not found.');
    }
    return conversation;
  }

  ConversationModel _copyConversation(
    ConversationModel conversation, {
    String? lastMessage,
    DateTime? updatedAt,
    int? unreadCount,
    bool? muted,
  }) => ConversationModel(
    id: conversation.id,
    participantId: conversation.participantId,
    participantName: conversation.participantName,
    participantAvatar: conversation.participantAvatar,
    listingId: conversation.listingId,
    listingTitle: conversation.listingTitle,
    listingImage: conversation.listingImage,
    listingPrice: conversation.listingPrice,
    lastMessage: lastMessage ?? conversation.lastMessage,
    updatedAt: updatedAt ?? conversation.updatedAt,
    unreadCount: unreadCount ?? conversation.unreadCount,
    muted: muted ?? conversation.muted,
  );
}
