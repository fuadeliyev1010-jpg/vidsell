import 'dart:convert';

import 'package:vidsell/features/messages/model/chat_message_model.dart';

sealed class ChatRealtimeEvent {
  const ChatRealtimeEvent();
}

final class ChatRealtimeConnected extends ChatRealtimeEvent {
  const ChatRealtimeConnected();
}

final class ChatRealtimeMessageCreated extends ChatRealtimeEvent {
  const ChatRealtimeMessageCreated({
    required this.conversationId,
    required this.message,
  });

  final String conversationId;
  final ChatMessageModel message;
}

final class ChatRealtimeMessageDeleted extends ChatRealtimeEvent {
  const ChatRealtimeMessageDeleted({
    required this.conversationId,
    required this.messageId,
  });

  final String conversationId;
  final String messageId;
}

final class ChatRealtimeConversationDeleted extends ChatRealtimeEvent {
  const ChatRealtimeConversationDeleted(this.conversationId);

  final String conversationId;
}

class ChatSseParser {
  ChatSseParser({this.mediaOrigin});

  final String? mediaOrigin;
  String _buffer = '';
  String? _eventType;
  final List<String> _data = [];

  List<ChatRealtimeEvent> add(String chunk) {
    _buffer += chunk;
    final events = <ChatRealtimeEvent>[];
    var newline = _buffer.indexOf('\n');
    while (newline >= 0) {
      var line = _buffer.substring(0, newline);
      _buffer = _buffer.substring(newline + 1);
      if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
      if (line.isEmpty) {
        final event = _dispatch();
        if (event != null) events.add(event);
      } else if (!line.startsWith(':')) {
        final separator = line.indexOf(':');
        final field = separator < 0 ? line : line.substring(0, separator);
        var value = separator < 0 ? '' : line.substring(separator + 1);
        if (value.startsWith(' ')) value = value.substring(1);
        if (field == 'event') _eventType = value;
        if (field == 'data') _data.add(value);
      }
      newline = _buffer.indexOf('\n');
    }
    return events;
  }

  ChatRealtimeEvent? _dispatch() {
    final type = _eventType;
    final payload = _data.join('\n');
    _eventType = null;
    _data.clear();
    if (type == null || type.isEmpty) return null;
    if (type == 'connected') return const ChatRealtimeConnected();
    if (payload.isEmpty) return null;

    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return null;
      final json = Map<String, dynamic>.from(decoded);
      switch (type) {
        case 'message.created':
          final conversationId = json['conversationId'];
          final rawMessage = json['message'];
          if (conversationId is! String || rawMessage is! Map) return null;
          final messageJson = Map<String, dynamic>.from(rawMessage)
            ..['conversationId'] = conversationId;
          return ChatRealtimeMessageCreated(
            conversationId: conversationId,
            message: ChatMessageModel.fromJson(
              messageJson,
              mediaOrigin: mediaOrigin,
            ),
          );
        case 'message.deleted':
          final conversationId = json['conversationId'];
          final messageId = json['messageId'];
          if (conversationId is! String || messageId is! String) return null;
          return ChatRealtimeMessageDeleted(
            conversationId: conversationId,
            messageId: messageId,
          );
        case 'conversation.deleted':
          final conversationId = json['conversationId'];
          if (conversationId is! String) return null;
          return ChatRealtimeConversationDeleted(conversationId);
        default:
          return null;
      }
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
