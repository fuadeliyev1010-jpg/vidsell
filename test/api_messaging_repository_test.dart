import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/features/messages/repositories/api_messaging_repository.dart';
import 'package:vidsell/features/messages/model/conversation_model.dart';

void main() {
  test('fetches every conversation page', () async {
    final adapter = _MessagingResponseAdapter(paginatedConversations: true);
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

    final conversations = await ApiMessagingRepository(
      client,
    ).fetchConversations();

    expect(conversations.map((conversation) => conversation.id), [
      'conversation-page-1',
      'conversation-page-2',
    ]);
    expect(
      adapter.requests
          .where((request) => request.path == '/conversations')
          .map((request) => request.queryParameters['page']),
      [1, 2],
    );
  });

  test('deduplicates only identical participant and product pairs', () {
    ConversationModel conversation(String id, String? productId) =>
        ConversationModel(
          id: id,
          participantId: 'seller-1',
          participantName: 'Seller',
          listingId: productId,
          lastMessage: '',
          updatedAt: null,
          unreadCount: 0,
        );

    final unique = uniqueConversationThreads([
      conversation('same-product-1', 'listing-1'),
      conversation('same-product-duplicate', 'listing-1'),
      conversation('other-product', 'listing-2'),
      conversation('no-product', null),
      conversation('no-product-duplicate', null),
    ]);

    expect(unique.map((conversation) => conversation.id), [
      'same-product-1',
      'other-product',
      'no-product',
    ]);
  });

  test('parses OpenAPI conversation user fullName and nested phone', () {
    final conversation = ConversationModel.fromJson({
      'id': 'conversation-1',
      'otherUser': {
        'id': 'seller-1',
        'fullName': 'Seller Name',
        'phone': {'countryCode': '+994', 'phoneNumber': '505005050'},
      },
      'product': {'id': 'listing-1', 'title': 'Camera', 'price': 500},
      'lastMessage': {'content': 'Question'},
      'updatedAt': '2026-11-14T12:00:00Z',
      'unreadCount': 0,
    });

    expect(conversation.otherUser.fullName, 'Seller Name');
    expect(conversation.otherUser.phoneDetails?.countryCode, '+994');
    expect(conversation.otherUser.phoneDetails?.phoneNumber, '505005050');
    expect(conversation.product?.id, 'listing-1');
  });

  test('creates a store conversation without productId', () async {
    final adapter = _MessagingResponseAdapter();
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

    await ApiMessagingRepository(client).createConversation(
      recipientId: 'seller-1',
      productId: null,
      content: 'Hello store',
      participantName: 'Store',
    );

    expect(adapter.requests.single.data, {
      'recipientId': 'seller-1',
      'content': 'Hello store',
    });
  });

  test(
    'loads conversations and messages using stable IDs and listing context',
    () async {
      final adapter = _MessagingResponseAdapter();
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

      final repository = ApiMessagingRepository(client);
      final conversations = await repository.fetchConversations();
      final messages = await repository.fetchMessages('conversation-1');

      expect(conversations.single.id, 'conversation-1');
      expect(conversations.single.listingId, 'listing-1');
      expect(conversations.single.listingTitle, 'Camera');
      expect(conversations.single.unreadCount, 2);
      expect(messages.single.id, 'message-1');
      expect(messages.single.conversationId, 'conversation-1');
      expect(messages.single.text, 'Is it available?');
      expect(messages.single.senderId, 'seller-1');
      expect(adapter.requests.map((request) => request.path), [
        '/conversations',
        '/conversations/conversation-1/messages',
      ]);
    },
  );

  test(
    'creates conversations, sends messages, and persists notification reads',
    () async {
      final adapter = _MessagingResponseAdapter();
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
      final repository = ApiMessagingRepository(client);

      final conversation = await repository.createConversation(
        recipientId: 'seller-1',
        productId: 'listing-1',
        content: '  Hello  ',
        participantName: 'Seller',
        listingTitle: 'Camera',
      );
      final message = await repository.sendMessage(
        conversation.id,
        'Second message',
      );
      await repository.markConversationRead(conversation.id);
      await repository.setConversationMuted(conversation.id, true);
      await repository.setConversationMuted(conversation.id, false);
      final notifications = await repository.fetchNotifications();
      await repository.markNotificationRead(notifications.single.id);
      await repository.markAllNotificationsRead();
      await repository.deleteMessages(conversation.id, [message.id]);
      await expectLater(
        repository.clearMessages(conversation.id),
        throwsUnsupportedError,
      );
      await repository.deleteConversations([conversation.id]);
      await repository.deleteNotification(notifications.single.id);

      expect(conversation.id, 'conversation-2');
      expect(message.conversationId, 'conversation-2');
      expect(message.isMe, isTrue);
      expect(notifications.single.id, 'notification-1');
      expect(adapter.requests[0].data, {
        'recipientId': 'seller-1',
        'productId': 'listing-1',
        'content': 'Hello',
      });
      expect(adapter.requests[1].data, {'content': 'Second message'});
      expect(adapter.requests[2].path, '/conversations/conversation-2/read');
      expect(adapter.requests[2].data, isNull);
      expect(adapter.requests[3].path, '/conversations/conversation-2/mute');
      expect(adapter.requests[3].method, 'POST');
      expect(adapter.requests[4].path, '/conversations/conversation-2/mute');
      expect(adapter.requests[4].method, 'DELETE');
      expect(adapter.requests[5].path, '/notifications');
      expect(adapter.requests[6].path, '/notifications/notification-1/read');
      expect(adapter.requests[7].path, '/notifications/read-all');
      expect(adapter.requests.skip(8).map((request) => request.path), [
        '/conversations/conversation-2/messages/message-2',
        '/conversations/conversation-2',
        '/notifications/notification-1',
      ]);
    },
  );
}

class _MessagingResponseAdapter implements HttpClientAdapter {
  _MessagingResponseAdapter({this.paginatedConversations = false});

  final bool paginatedConversations;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final dynamic body;
    if (options.method == 'GET' && options.path == '/conversations') {
      final page = options.queryParameters['page'] as int? ?? 1;
      final productId = paginatedConversations ? 'listing-$page' : 'listing-1';
      body = {
        'items': [
          {
            'id': paginatedConversations
                ? 'conversation-page-$page'
                : 'conversation-1',
            'otherUser': {'id': 'seller-1', 'fullName': 'Seller'},
            'product': {
              'id': productId,
              'title': 'Camera',
              'imageUrl': 'https://cdn.example.test/camera.jpg',
              'price': 500,
            },
            'lastMessage': {'content': 'Is it available?'},
            'updatedAt': '2026-10-30T12:00:00Z',
            'unreadCount': 2,
          },
        ],
        'page': page,
        'size': 10,
        'totalElements': paginatedConversations ? 2 : 1,
        'totalPages': paginatedConversations ? 2 : 1,
        'last': !paginatedConversations || page == 2,
      };
    } else if (options.method == 'GET' &&
        options.path == '/conversations/conversation-1/messages') {
      body = {
        'items': [
          {
            'id': 'message-1',
            'conversationId': 'conversation-1',
            'senderId': 'seller-1',
            'content': 'Is it available?',
            'createdAt': '2026-10-30T12:00:00Z',
          },
        ],
        'page': 1,
        'size': 30,
        'totalElements': 1,
        'totalPages': 1,
        'last': true,
      };
    } else if (options.method == 'POST' && options.path == '/conversations') {
      body = {
        'id': 'conversation-2',
        'otherUser': {'id': 'seller-1', 'fullName': 'Seller'},
        'product': {'id': 'listing-1', 'title': 'Camera', 'price': 500},
        'lastMessage': {
          'content': 'Hello',
          'createdAt': '2026-10-30T12:01:00Z',
          'readAt': null,
        },
        'updatedAt': '2026-10-30T12:01:00Z',
        'unreadCount': 0,
        'muted': false,
      };
    } else if (options.method == 'POST' &&
        options.path == '/conversations/conversation-2/messages') {
      body = {
        'id': 'message-2',
        'conversationId': 'conversation-2',
        'senderId': 'current-user',
        'content': 'Hello',
        'createdAt': '2026-10-30T12:01:00Z',
      };
    } else if (options.method == 'GET' && options.path == '/notifications') {
      body = {
        'items': [
          {
            'id': 'notification-1',
            'type': 'MESSAGE',
            'title': 'New message',
            'body': 'You received a message',
            'createdAt': '2026-10-30T12:00:00Z',
            'read': false,
          },
        ],
        'page': 1,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
        'last': true,
      };
    } else if (options.method == 'DELETE' &&
        options.path == '/conversations/conversation-2/messages/message-2') {
      body = {};
    } else {
      body = {};
    }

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
