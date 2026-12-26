import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/auth/models/auth_session.dart';
import 'package:vidsell/features/messages/realtime/chat_realtime_service.dart';
import 'package:vidsell/models/user/user.dart';

void main() {
  test('two starts while connecting open only one event stream', () async {
    final adapter = _EventStreamAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'))
      ..httpClientAdapter = adapter;
    final client = ApiClient(
      config: const AppConfig(
        apiBaseUrl: 'https://api.example.test/api/v1',
        useMockBackend: false,
      ),
      dio: dio,
    );
    final service = ChatRealtimeService(client);
    final connected = Completer<void>();
    final connectionSubscription = service.connectionStates.listen((value) {
      if (value && !connected.isCompleted) connected.complete();
    });
    addTearDown(() async {
      await connectionSubscription.cancel();
      await service.dispose();
      await adapter.closeStreams();
      client.dispose();
      dio.close(force: true);
    });

    service.start('user-1');
    service.start('user-1');
    await adapter.firstRequest.future.timeout(const Duration(seconds: 1));
    await connected.future.timeout(const Duration(seconds: 1));
    service.start('user-1');

    expect(adapter.requestPaths, ['/events']);
    expect(adapter.connectTimeouts, [const Duration(seconds: 10)]);
  });

  test(
    '429 retries after five seconds without refreshing or expiring session',
    () async {
      final adapter = _EventStreamAdapter(statusCodes: [429, 200]);
      final refreshAdapter = _CountingAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'))
        ..httpClientAdapter = adapter;
      final refreshDio = Dio(
        BaseOptions(baseUrl: 'https://api.example.test/api/v1'),
      )..httpClientAdapter = refreshAdapter;
      final sessionStore = InMemorySessionStore();
      await sessionStore.write(
        const AuthSession(
          accessToken: 'access',
          refreshToken: 'refresh',
          user: User(id: 'user-1'),
        ),
      );
      final client = ApiClient(
        config: const AppConfig(
          apiBaseUrl: 'https://api.example.test/api/v1',
          useMockBackend: false,
        ),
        sessionStore: sessionStore,
        dio: dio,
        refreshDio: refreshDio,
      );
      final service = ChatRealtimeService(client);
      final connected = Completer<void>();
      final connectionStates = <bool>[];
      final connectionSubscription = service.connectionStates.listen((value) {
        connectionStates.add(value);
        if (value && !connected.isCompleted) connected.complete();
      });
      var sessionExpiredEvents = 0;
      final expiredSubscription = client.onSessionExpired.listen((_) {
        sessionExpiredEvents++;
      });
      final stopwatch = Stopwatch()..start();
      addTearDown(() async {
        await connectionSubscription.cancel();
        await expiredSubscription.cancel();
        await service.dispose();
        await adapter.closeStreams();
        client.dispose();
        dio.close(force: true);
        refreshDio.close(force: true);
      });

      service.start('user-1');
      await adapter.firstRequest.future.timeout(const Duration(seconds: 1));
      await adapter.secondRequest.future.timeout(const Duration(seconds: 7));
      await connected.future.timeout(const Duration(seconds: 1));

      expect(
        stopwatch.elapsed,
        greaterThanOrEqualTo(const Duration(seconds: 5)),
      );
      expect(connectionStates, [true]);
      expect(refreshAdapter.requests, 0);
      expect(sessionExpiredEvents, 0);
      expect(await sessionStore.read(), isNotNull);
    },
  );

  test('event-stream timeout does not refresh or expire the session', () async {
    final adapter = _TimeoutEventStreamAdapter();
    final refreshAdapter = _CountingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'))
      ..httpClientAdapter = adapter;
    final refreshDio = Dio(
      BaseOptions(baseUrl: 'https://api.example.test/api/v1'),
    )..httpClientAdapter = refreshAdapter;
    final sessionStore = InMemorySessionStore();
    await sessionStore.write(
      const AuthSession(
        accessToken: 'access',
        refreshToken: 'refresh',
        user: User(id: 'user-1'),
      ),
    );
    final client = ApiClient(
      config: const AppConfig(
        apiBaseUrl: 'https://api.example.test/api/v1',
        useMockBackend: false,
      ),
      sessionStore: sessionStore,
      dio: dio,
      refreshDio: refreshDio,
    );
    final service = ChatRealtimeService(client);
    var sessionExpiredEvents = 0;
    final expiredSubscription = client.onSessionExpired.listen((_) {
      sessionExpiredEvents++;
    });
    addTearDown(() async {
      await expiredSubscription.cancel();
      await service.dispose();
      client.dispose();
      dio.close(force: true);
      refreshDio.close(force: true);
    });

    service.start('user-1');
    await adapter.requestStarted.future.timeout(const Duration(seconds: 1));
    await Future<void>.delayed(Duration.zero);

    expect(refreshAdapter.requests, 0);
    expect(sessionExpiredEvents, 0);
    expect(await sessionStore.read(), isNotNull);
  });
}

class _EventStreamAdapter implements HttpClientAdapter {
  _EventStreamAdapter({this.statusCodes = const [200]});

  final List<int> statusCodes;
  final firstRequest = Completer<void>();
  final secondRequest = Completer<void>();
  final requestPaths = <String>[];
  final connectTimeouts = <Duration?>[];
  final _controllers = <StreamController<Uint8List>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestPaths.add(options.path);
    connectTimeouts.add(options.connectTimeout);
    final controller = StreamController<Uint8List>();
    _controllers.add(controller);
    if (requestPaths.length == 1 && !firstRequest.isCompleted) {
      firstRequest.complete();
    }
    if (requestPaths.length == 2 && !secondRequest.isCompleted) {
      secondRequest.complete();
    }
    return ResponseBody(
      controller.stream,
      statusCodes[requestPaths.length - 1],
      headers: {
        Headers.contentTypeHeader: ['text/event-stream'],
      },
    );
  }

  Future<void> closeStreams() async {
    for (final controller in _controllers) {
      if (!controller.isClosed) await controller.close();
    }
  }

  @override
  void close({bool force = false}) {}
}

class _TimeoutEventStreamAdapter implements HttpClientAdapter {
  final requestStarted = Completer<void>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestStarted.complete();
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionTimeout,
    );
  }

  @override
  void close({bool force = false}) {}
}

class _CountingAdapter implements HttpClientAdapter {
  int requests = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests++;
    return ResponseBody.fromString('{}', 401);
  }

  @override
  void close({bool force = false}) {}
}
