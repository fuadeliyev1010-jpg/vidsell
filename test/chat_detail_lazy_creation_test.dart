import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/messages/model/chat_message_model.dart';
import 'package:vidsell/features/messages/model/conversation_model.dart';
import 'package:vidsell/features/messages/pages/chat_detail_page.dart';
import 'package:vidsell/features/messages/repositories/messaging_repository.dart';
import 'package:vidsell/features/messages/realtime/chat_realtime_service.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/features/auth/models/auth_session.dart';
import 'package:vidsell/models/common/api_error.dart';
import 'package:vidsell/models/user/user.dart';

void main() {
  testWidgets(
    'opening a new chat loads conversations but does not create one',
    (tester) async {
      final repository = _RecordingMessagingRepository();
      final authBloc = AuthBloc();
      addTearDown(authBloc.close);
      await _pumpChat(
        tester,
        repository: repository,
        authBloc: authBloc,
        page: const ChatDetailPage(
          sellerId: 'seller-1',
          userName: 'Seller',
          userAvatar: null,
        ),
      );

      final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
      expect(repository.fetchConversationsCalls, 1);
      expect(repository.createCalls, isEmpty);
      expect(find.text(l10n.noMessages), findsOneWidget);
      expect(find.byKey(const ValueKey('chatMessageInput')), findsOneWidget);
    },
  );

  testWidgets('store chat creates on the first send and reuses the ID', (
    tester,
  ) async {
    final repository = _RecordingMessagingRepository();
    final authBloc = AuthBloc();
    addTearDown(authBloc.close);
    await _pumpChat(
      tester,
      repository: repository,
      authBloc: authBloc,
      page: const ChatDetailPage(
        sellerId: 'seller-1',
        userName: 'Store',
        userAvatar: null,
      ),
    );

    await _sendText(tester, '  Hello store  ');
    expect(repository.createCalls, hasLength(1));
    expect(repository.createCalls.single.recipientId, 'seller-1');
    expect(repository.createCalls.single.productId, isNull);
    expect(repository.createCalls.single.content, 'Hello store');
    expect(find.text('Hello store'), findsOneWidget);

    await _sendText(tester, 'Second message');
    expect(repository.sendCalls, [('created-1', 'Second message')]);
    expect(find.text('Second message'), findsOneWidget);
  });

  testWidgets('listing quick reply is sent as the initial message', (
    tester,
  ) async {
    final repository = _RecordingMessagingRepository();
    final authBloc = AuthBloc();
    addTearDown(authBloc.close);
    await _pumpChat(
      tester,
      repository: repository,
      authBloc: authBloc,
      page: const ChatDetailPage(
        sellerId: 'seller-1',
        listingId: 'listing-1',
        listingTitle: 'Camera',
        initialMessage: 'Merhaba, hâlâ güncel mi?',
        userName: 'Seller',
        userAvatar: null,
      ),
    );

    expect(repository.createCalls, hasLength(1));
    expect(repository.createCalls.single.productId, 'listing-1');
    expect(repository.createCalls.single.content, 'Merhaba, hâlâ güncel mi?');
    expect(find.text('Merhaba, hâlâ güncel mi?'), findsOneWidget);
  });

  testWidgets(
    'existing conversation is reused for matching seller and listing',
    (tester) async {
      final repository = _RecordingMessagingRepository(
        conversations: [
          _conversation(
            id: 'other-listing',
            sellerId: 'seller-1',
            productId: 'listing-2',
          ),
          _conversation(
            id: 'matching-listing',
            sellerId: 'seller-1',
            productId: 'listing-1',
          ),
        ],
        messagesByConversation: {
          'matching-listing': [_message('old-message', 'Existing message')],
        },
      );
      final authBloc = AuthBloc();
      addTearDown(authBloc.close);
      await _pumpChat(
        tester,
        repository: repository,
        authBloc: authBloc,
        page: const ChatDetailPage(
          sellerId: 'seller-1',
          listingId: 'listing-1',
          userName: 'Seller',
          userAvatar: null,
        ),
      );

      expect(repository.createCalls, isEmpty);
      expect(repository.fetchedMessageConversationIds, ['matching-listing']);
      expect(repository.readConversationIds, ['matching-listing']);
      expect(find.text('Existing message'), findsOneWidget);

      await _sendText(tester, 'Reply');
      expect(repository.sendCalls, [('matching-listing', 'Reply')]);
    },
  );

  testWidgets('productless chat reuses only a productless conversation', (
    tester,
  ) async {
    final repository = _RecordingMessagingRepository(
      conversations: [
        _conversation(
          id: 'listing-conversation',
          sellerId: 'seller-1',
          productId: 'listing-1',
        ),
        _conversation(id: 'store-conversation', sellerId: 'seller-1'),
      ],
      messagesByConversation: {
        'store-conversation': [_message('store-message', 'Store message')],
      },
    );
    final authBloc = AuthBloc();
    addTearDown(authBloc.close);
    await _pumpChat(
      tester,
      repository: repository,
      authBloc: authBloc,
      page: const ChatDetailPage(
        sellerId: 'seller-1',
        userName: 'Seller',
        userAvatar: null,
      ),
    );

    expect(repository.createCalls, isEmpty);
    expect(repository.fetchedMessageConversationIds, ['store-conversation']);
    expect(repository.readConversationIds, ['store-conversation']);
    expect(find.text('Store message'), findsOneWidget);
  });

  testWidgets('product listing chat does not reuse a store conversation', (
    tester,
  ) async {
    final repository = _RecordingMessagingRepository(
      conversations: [
        _conversation(id: 'store-conversation', sellerId: 'seller-1'),
      ],
    );
    final authBloc = AuthBloc();
    addTearDown(authBloc.close);
    await _pumpChat(
      tester,
      repository: repository,
      authBloc: authBloc,
      page: const ChatDetailPage(
        sellerId: 'seller-1',
        listingId: 'listing-1',
        userName: 'Seller',
        userAvatar: null,
      ),
    );

    expect(repository.fetchedMessageConversationIds, isEmpty);
    expect(repository.createCalls, isEmpty);
    expect(find.text('Henüz mesaj yok'), findsOneWidget);

    await _sendText(tester, 'Question');
    expect(repository.createCalls.single.productId, 'listing-1');
  });

  testWidgets('blank text cannot be sent', (tester) async {
    final repository = _RecordingMessagingRepository();
    final authBloc = AuthBloc();
    addTearDown(authBloc.close);
    await _pumpChat(
      tester,
      repository: repository,
      authBloc: authBloc,
      page: const ChatDetailPage(
        sellerId: 'seller-1',
        userName: 'Seller',
        userAvatar: null,
      ),
    );

    final sendButton = tester.widget<IconButton>(
      find.byKey(const ValueKey('chatSendButton')),
    );
    expect(sendButton.onPressed, isNull);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('chatMessageInput')))
          .maxLength,
      2000,
    );
    expect(repository.createCalls, isEmpty);
  });

  testWidgets('400 shows server reason, code and details without auto retry', (
    tester,
  ) async {
    final repository = _RecordingMessagingRepository(
      createError: const ApiException(
        'boş değer olamaz',
        statusCode: 400,
        apiError: ApiError(
          code: 'VALIDATION_FAILED',
          error: 'boş değer olamaz',
          details: ['content must not be blank'],
        ),
      ),
    );
    final authBloc = AuthBloc();
    addTearDown(authBloc.close);
    await _pumpChat(
      tester,
      repository: repository,
      authBloc: authBloc,
      page: const ChatDetailPage(
        sellerId: 'seller-1',
        userName: 'Seller',
        userAvatar: null,
      ),
    );

    await _sendText(tester, 'Hello');

    expect(repository.createCalls, hasLength(1));
    expect(find.textContaining('HTTP 400'), findsOneWidget);
    expect(find.textContaining('VALIDATION_FAILED'), findsOneWidget);
    expect(find.textContaining('boş değer olamaz'), findsOneWidget);
    expect(find.textContaining('content must not be blank'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
  });

  testWidgets('own chat has no composer and never creates a conversation', (
    tester,
  ) async {
    final repository = _RecordingMessagingRepository();
    final authBloc = _AuthenticatedAuthBloc('seller-1');
    addTearDown(authBloc.close);
    await _pumpChat(
      tester,
      repository: repository,
      authBloc: authBloc,
      page: const ChatDetailPage(
        sellerId: 'seller-1',
        userName: 'Seller',
        userAvatar: null,
      ),
    );

    expect(repository.fetchConversationsCalls, 0);
    expect(repository.createCalls, isEmpty);
    expect(find.byKey(const ValueKey('chatMessageInput')), findsNothing);
    expect(find.byIcon(Icons.phone_outlined), findsNothing);
  });

  testWidgets('phone button uses the other user phone in a direct chat', (
    tester,
  ) async {
    final repository = _RecordingMessagingRepository(
      messagesByConversation: {
        'conversation-1': [_message('message-1', 'Hello')],
      },
    );
    final authBloc = AuthBloc();
    addTearDown(authBloc.close);
    await _pumpChat(
      tester,
      repository: repository,
      authBloc: authBloc,
      page: ChatDetailPage(
        conversationId: 'conversation-1',
        otherUserId: 'seller-1',
        initialConversation: _conversation(
          id: 'conversation-1',
          sellerId: 'seller-1',
          phoneCountryCode: '+994',
          phoneNumber: '505005050',
        ),
        userName: 'Seller',
        userAvatar: null,
      ),
    );

    expect(repository.fetchedMessageConversationIds, ['conversation-1']);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('chatCallButton')))
          .onPressed,
      isNotNull,
    );
  });
}

Future<void> _pumpChat(
  WidgetTester tester, {
  required _RecordingMessagingRepository repository,
  required AuthBloc authBloc,
  required ChatDetailPage page,
}) async {
  tester.view.physicalSize = const Size(375, 812);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final realtimeService = ChatRealtimeService.disabled();
  addTearDown(realtimeService.dispose);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, _) => RepositoryProvider<ChatRealtimeService>.value(
        value: realtimeService,
        child: RepositoryProvider<MessagingRepository>.value(
          value: repository,
          child: BlocProvider<AuthBloc>.value(
            value: authBloc,
            child: MaterialApp(
              locale: const Locale('tr'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: page,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _sendText(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const ValueKey('chatMessageInput')), text);
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('chatSendButton')));
  await tester.pumpAndSettle();
}

ConversationModel _conversation({
  required String id,
  required String sellerId,
  String? productId,
  String? phoneCountryCode,
  String? phoneNumber,
}) => ConversationModel(
  id: id,
  participantId: sellerId,
  participantName: 'Seller',
  listingId: productId,
  lastMessage: 'Existing message',
  updatedAt: DateTime(2026, 11, 13),
  unreadCount: 0,
  participantPhoneCountryCode: phoneCountryCode,
  participantPhoneNumber: phoneNumber,
);

ChatMessageModel _message(String id, String text) => ChatMessageModel(
  id: id,
  conversationId: 'matching-listing',
  text: text,
  createdAt: DateTime(2026, 11, 13),
  isMe: false,
);

class _RecordingMessagingRepository implements MessagingRepository {
  _RecordingMessagingRepository({
    this.conversations = const [],
    this.messagesByConversation = const {},
    this.createError,
  });

  final List<ConversationModel> conversations;
  final Map<String, List<ChatMessageModel>> messagesByConversation;
  final Object? createError;
  final createCalls =
      <({String recipientId, String? productId, String content})>[];
  final sendCalls = <(String conversationId, String content)>[];
  final fetchedMessageConversationIds = <String>[];
  final readConversationIds = <String>[];
  int fetchConversationsCalls = 0;
  int _nextMessageId = 0;

  @override
  Future<List<ConversationModel>> fetchConversations() async {
    fetchConversationsCalls++;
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
    createCalls.add((
      recipientId: recipientId,
      productId: productId,
      content: content,
    ));
    if (createError != null) throw createError!;
    return ConversationModel(
      id: 'created-1',
      participantId: recipientId,
      participantName: participantName,
      participantAvatar: participantAvatar,
      listingId: productId,
      listingTitle: listingTitle,
      listingImage: listingImage,
      listingPrice: listingPrice,
      lastMessage: content,
      updatedAt: DateTime(2026, 11, 13),
      unreadCount: 0,
    );
  }

  @override
  Future<List<ChatMessageModel>> fetchMessages(String conversationId) async {
    fetchedMessageConversationIds.add(conversationId);
    return messagesByConversation[conversationId] ?? const [];
  }

  @override
  Future<void> markConversationRead(String conversationId) async {
    readConversationIds.add(conversationId);
  }

  @override
  Future<ChatMessageModel> sendMessage(
    String conversationId,
    String text,
  ) async {
    sendCalls.add((conversationId, text));
    return ChatMessageModel(
      id: 'sent-${_nextMessageId++}',
      conversationId: conversationId,
      text: text,
      createdAt: DateTime(2026, 11, 13),
      isMe: true,
    );
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AuthenticatedAuthBloc extends AuthBloc {
  _AuthenticatedAuthBloc(String userId) : super() {
    emit(
      AuthState(
        status: AuthStatus.authenticated,
        session: AuthSession(
          accessToken: 'access',
          refreshToken: 'refresh',
          user: User(id: userId),
        ),
      ),
    );
  }
}
