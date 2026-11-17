import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/features/messages/realtime/chat_realtime_event.dart';

void main() {
  test('parses split SSE frames and ignores heartbeat comments', () {
    final parser = ChatSseParser();

    expect(
      parser.add(
        ': heartbeat\n\nevent: message.created\ndata: {"conversationId":"c1",',
      ),
      isEmpty,
    );
    final events = parser.add(
      '\ndata: "message":{"id":"m1","senderId":"u1","content":"Hi",'
      '"createdAt":"2026-01-01T00:00:00Z"}}\n\n',
    );

    expect(events, hasLength(1));
    final event = events.single as ChatRealtimeMessageCreated;
    expect(event.conversationId, 'c1');
    expect(event.message.id, 'm1');
    expect(event.message.text, 'Hi');
  });

  test('parses message and conversation deletion events', () {
    final parser = ChatSseParser();
    final events = parser.add(
      'event: message.deleted\ndata: {"conversationId":"c1","messageId":"m1"}'
      '\n\nevent: conversation.deleted\n'
      'data: {"conversationId":"c2"}\n\n',
    );

    expect(events, [
      isA<ChatRealtimeMessageDeleted>()
          .having((event) => event.conversationId, 'conversationId', 'c1')
          .having((event) => event.messageId, 'messageId', 'm1'),
      isA<ChatRealtimeConversationDeleted>().having(
        (event) => event.conversationId,
        'conversationId',
        'c2',
      ),
    ]);
  });
}
