import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/auth/models/auth_session.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/auth/repositories/api_auth_repository.dart';
import 'package:vidsell/models/user/user.dart';

void main() {
  test(
    '401 retries consumed multipart bytes and preserves upload progress',
    () async {
      final uploads = _UploadAdapter();
      final (client, _, dio, refreshDio) = await _createClient(
        uploads,
        _SuccessfulRefreshAdapter(),
      );
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
        refreshDio.close(force: true);
      });
      var completions = 0;
      final result = await client.postMultipart(
        '/videos',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes([1, 2, 3], filename: 'movie.mp4'),
        }),
        onSendProgress: (sent, total) {
          if (sent == total) completions++;
        },
      );
      expect(result, {'ok': true});
      expect(uploads.bodies, hasLength(2));
      expect(uploads.bodies.last, uploads.bodies.first);
      expect(completions, 2);
    },
  );

  for (final rejected in [true, false]) {
    test(
      'late refresh (rejected = $rejected) cannot change a replacement session',
      () async {
        final refresh = _PausedAdapter();
        final (client, store, dio, refreshDio) = await _createClient(
          _AlwaysUnauthorizedAdapter(),
          refresh,
        );
        addTearDown(() {
          client.dispose();
          dio.close(force: true);
          refreshDio.close(force: true);
        });
        var expired = false;
        final subscription = client.onSessionExpired.listen(
          (_) => expired = true,
        );
        addTearDown(subscription.cancel);
        final result = client.refreshTokenManually();
        await refresh.started.future;
        const newer = AuthSession(
          accessToken: 'other',
          refreshToken: 'other-refresh',
          user: User(id: 'other'),
        );
        await store.write(newer);
        refresh.response.complete(
          rejected
              ? _unauthorized()
              : _jsonResponse({'accessToken': 'obsolete'}),
        );
        expect(await result, isNull);
        await Future<void>.delayed(Duration.zero);
        expect(expired, isFalse);
        expect(await store.read(), newer);
      },
    );
  }

  test(
    'local logout completes offline and pending refresh cannot restore the session',
    () async {
      final refresh = _PausedAdapter();
      final remote = _PausedAdapter();
      final (client, store, dio, refreshDio) = await _createClient(
        remote,
        refresh,
      );
      final bloc = AuthBloc(
        repository: ApiAuthRepository(client: client, sessionStore: store),
      );
      addTearDown(() async {
        await bloc.close();
        client.dispose();
        dio.close(force: true);
        refreshDio.close(force: true);
      });
      bloc.add(const AuthStarted());
      await bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.authenticated,
      );
      final result = client.refreshTokenManually();
      await refresh.started.future;
      bloc.add(const AuthLoggedOut());
      await bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.unauthenticated,
      );
      expect(await store.read(), isNull);
      final request = await remote.started.future;
      expect(request.path, '/auth/logout');
      expect(request.headers['Authorization'], 'Bearer stale-access');
      remote.response.completeError(
        DioException(
          requestOptions: request,
          type: DioExceptionType.connectionError,
        ),
      );
      refresh.response.complete(_jsonResponse({'accessToken': 'obsolete'}));
      expect(await result, isNull);
      expect(await store.read(), isNull);
      expect(bloc.state.session, isNull);
    },
  );

  test('retry 401 retains refreshed session for later requests', () async {
    final requestAdapter = _RetryUnauthorizedAdapter();
    final refreshAdapter = _SuccessfulRefreshAdapter();
    final (client, sessionStore, dio, refreshDio) = await _createClient(
      requestAdapter,
      refreshAdapter,
    );
    addTearDown(() {
      client.dispose();
      dio.close(force: true);
      refreshDio.close(force: true);
    });

    await expectLater(
      client.get('/legacy/resource'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          401,
        ),
      ),
    );

    final refreshedSession = await sessionStore.read();
    expect(refreshedSession?.accessToken, 'fresh-access');
    expect(refreshedSession?.refreshToken, 'fresh-refresh');
    expect(requestAdapter.headersFor('/legacy/resource'), [
      'Bearer stale-access',
      'Bearer fresh-access',
    ]);

    expect(await client.get('/users/me'), {'id': 'user-id'});
    expect(requestAdapter.lastHeaderFor('/users/me'), 'Bearer fresh-access');
    expect(refreshAdapter.requests, hasLength(1));
  });

  test(
    'concurrent 401s share one refresh and do not retry in a loop',
    () async {
      final requestAdapter = _AlwaysUnauthorizedAdapter();
      final refreshAdapter = _SuccessfulRefreshAdapter(
        delay: const Duration(milliseconds: 25),
      );
      final (client, sessionStore, dio, refreshDio) = await _createClient(
        requestAdapter,
        refreshAdapter,
      );
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
        refreshDio.close(force: true);
      });

      await Future.wait([
        _expectUnauthorized(client.get('/resource/one')),
        _expectUnauthorized(client.get('/resource/two')),
        _expectUnauthorized(client.get('/resource/three')),
      ]);

      expect(refreshAdapter.requests, hasLength(1));
      expect(requestAdapter.requests, hasLength(6));
      expect(
        requestAdapter.requests
            .map((request) => request.headers['Authorization'])
            .where((header) => header == 'Bearer fresh-access'),
        hasLength(3),
      );
      expect((await sessionStore.read())?.accessToken, 'fresh-access');
    },
  );

  test(
    'refresh timeout keeps the session and fails with a friendly message',
    () async {
      final requestAdapter = _AlwaysUnauthorizedAdapter();
      final refreshAdapter = _FailingRefreshAdapter(
        DioExceptionType.receiveTimeout,
      );
      final (client, sessionStore, dio, refreshDio) = await _createClient(
        requestAdapter,
        refreshAdapter,
      );
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
        refreshDio.close(force: true);
      });

      await expectLater(
        client.get('/resource'),
        throwsA(
          isA<ApiException>()
              .having(
                (error) => error.message,
                'message',
                'Sunucuya ulaşılamıyor, tekrar deneyin',
              )
              .having((error) => error.statusCode, 'statusCode', isNull),
        ),
      );

      expect((await sessionStore.read())?.refreshToken, 'stale-refresh');
      expect(refreshAdapter.requests, hasLength(1));
    },
  );

  test('refresh 401 clears the session and notifies listeners', () async {
    final requestAdapter = _AlwaysUnauthorizedAdapter();
    final refreshAdapter = _UnauthorizedRefreshAdapter();
    final (client, sessionStore, dio, refreshDio) = await _createClient(
      requestAdapter,
      refreshAdapter,
    );
    var sessionExpiredEvents = 0;
    final subscription = client.onSessionExpired.listen((_) {
      sessionExpiredEvents++;
    });
    addTearDown(() async {
      await subscription.cancel();
      client.dispose();
      dio.close(force: true);
      refreshDio.close(force: true);
    });

    await _expectUnauthorized(client.get('/resource'));

    expect(await sessionStore.read(), isNull);
    expect(sessionExpiredEvents, 1);
    expect(refreshAdapter.requests, hasLength(1));
  });
}

Future<void> _expectUnauthorized(Future<dynamic> request) async {
  await expectLater(
    request,
    throwsA(
      isA<ApiException>().having(
        (error) => error.statusCode,
        'statusCode',
        401,
      ),
    ),
  );
}

Future<(ApiClient, InMemorySessionStore, Dio, Dio)> _createClient(
  HttpClientAdapter requestAdapter,
  HttpClientAdapter refreshAdapter,
) async {
  const baseUrl = 'https://api.example.test/api/v1';
  final dio = Dio(BaseOptions(baseUrl: baseUrl))
    ..httpClientAdapter = requestAdapter;
  final refreshDio = Dio(BaseOptions(baseUrl: baseUrl))
    ..httpClientAdapter = refreshAdapter;
  final sessionStore = InMemorySessionStore();
  await sessionStore.write(
    const AuthSession(
      accessToken: 'stale-access',
      refreshToken: 'stale-refresh',
      user: User(id: 'user-id'),
    ),
  );
  final client = ApiClient(
    config: const AppConfig(apiBaseUrl: baseUrl, useMockBackend: false),
    sessionStore: sessionStore,
    dio: dio,
    refreshDio: refreshDio,
  );
  return (client, sessionStore, dio, refreshDio);
}

class _PausedAdapter implements HttpClientAdapter {
  final started = Completer<RequestOptions>();
  final response = Completer<ResponseBody>();
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) {
    started.complete(options);
    return response.future;
  }

  @override
  void close({bool force = false}) {}
}

class _UploadAdapter implements HttpClientAdapter {
  final bodies = <List<int>>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    bodies.add(await stream!.expand((bytes) => bytes).toList());
    return bodies.length == 1 ? _unauthorized() : _jsonResponse({'ok': true});
  }

  @override
  void close({bool force = false}) {}
}

class _RetryUnauthorizedAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  List<String?> headersFor(String path) => requests
      .where((request) => request.path == path)
      .map((request) => request.headers['Authorization'] as String?)
      .toList();

  String? lastHeaderFor(String path) => requests
      .where((request) => request.path == path)
      .map((request) => request.headers['Authorization'] as String?)
      .lastOrNull;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.path == '/users/me' &&
        options.headers['Authorization'] == 'Bearer fresh-access') {
      return _jsonResponse({'id': 'user-id'});
    }
    return _unauthorized();
  }

  @override
  void close({bool force = false}) {}
}

class _AlwaysUnauthorizedAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    return _unauthorized();
  }

  @override
  void close({bool force = false}) {}
}

class _SuccessfulRefreshAdapter implements HttpClientAdapter {
  _SuccessfulRefreshAdapter({this.delay = Duration.zero});

  final Duration delay;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (delay != Duration.zero) await Future<void>.delayed(delay);
    return _jsonResponse({
      'accessToken': 'fresh-access',
      'refreshToken': 'fresh-refresh',
      'tokenType': 'Bearer',
    });
  }

  @override
  void close({bool force = false}) {}
}

class _FailingRefreshAdapter implements HttpClientAdapter {
  _FailingRefreshAdapter(this.failureType);

  final DioExceptionType failureType;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    throw DioException(requestOptions: options, type: failureType);
  }

  @override
  void close({bool force = false}) {}
}

class _UnauthorizedRefreshAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return _unauthorized();
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _unauthorized() => _jsonResponse({
  'code': 'UNAUTHORIZED',
  'message': 'Unauthorized',
}, statusCode: 401);

ResponseBody _jsonResponse(Object body, {int statusCode = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
