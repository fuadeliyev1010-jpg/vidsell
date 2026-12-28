import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/auth/repositories/api_auth_repository.dart';
import 'package:vidsell/features/auth/social_identity.dart';

class _Identity implements SocialIdentity {
  int count = 0;
  SocialCredential? answer;
  @override
  bool supported(SocialProvider provider) => true;
  @override
  Future<SocialCredential?> authenticate(SocialProvider provider) async {
    count++;
    await Future<void>.delayed(Duration.zero);
    return answer;
  }

  @override
  Future<void> signOut() async {}
}

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final revoked = Completer<void>();
  bool incomplete = false;
  int status = 200;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.path.endsWith('/auth/logout')) revoked.complete();
    return ResponseBody.fromString(
      jsonEncode({
        'accessToken': 'access',
        if (!incomplete) 'refreshToken': 'refresh',
        'user': {'id': 'person'},
      }),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late ApiAuthRepository repository;
  late InMemorySessionStore store;
  late _Adapter adapter;
  late _Identity identity;
  late AuthBloc bloc;
  setUp(() {
    store = InMemorySessionStore();
    adapter = _Adapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    final client = ApiClient(
      config: const AppConfig(),
      sessionStore: store,
      dio: dio,
    );
    repository = ApiAuthRepository(
      client: client,
      sessionStore: store,
      unregisterDevice: (session) =>
          client.unregisterSignedOutDevice(session, 'device'),
    );
    identity = _Identity();
    bloc = AuthBloc(repository: repository, identity: identity);
    addTearDown(() async {
      await bloc.close();
      client.dispose();
      dio.close(force: true);
    });
  });
  const google = SocialCredential.google('google-token');
  test('Google 404 tells the user that no account is linked', () async {
    adapter.status = 404;
    identity.answer = google;
    final failed = bloc.stream.firstWhere(
      (s) => s.operation == AuthOperation.failure,
    );
    bloc.add(const SocialLoginRequested(SocialProvider.google));
    expect((await failed).errorCode, 'GOOGLE_NOT_LINKED');
    expect(await store.read(), isNull);
  });
  const apple = SocialCredential.apple(
    'apple-token',
    authorizationCode: 'code',
    nonce: 'nonce',
  );
  for (final credential in [google, apple]) {
    test(
      '${credential.provider.name} exchanges provider credentials once and stores the API session',
      () async {
        identity.answer = credential;
        final success = bloc.stream.firstWhere(
          (s) =>
              s.status == AuthStatus.authenticated ||
              s.operation == AuthOperation.failure,
        );
        bloc.add(SocialLoginRequested(credential.provider));
        bloc.add(SocialLoginRequested(credential.provider));
        expect((await success).session?.user.id, 'person');
        expect(identity.count, 1);
        expect((await store.read())?.refreshToken, 'refresh');
        final request = adapter.requests.single;
        expect(request.path, endsWith('/auth/${credential.provider.name}'));
        expect(
          request.data,
          credential == google
              ? {'idToken': 'google-token'}
              : {
                  'identityToken': 'apple-token',
                  'authorizationCode': 'code',
                  'nonce': 'nonce',
                },
        );
      },
    );
  }
  test('cancelling provider returns to idle without a request', () async {
    final idle = bloc.stream.firstWhere(
      (s) => s.operation == AuthOperation.idle,
    );
    bloc.add(const SocialLoginRequested(SocialProvider.google));
    expect((await idle).session, isNull);
    expect(adapter.requests, isEmpty);
  });
  test('empty tokens and incomplete sessions are rejected', () async {
    await expectLater(
      repository.loginWithProvider(const SocialCredential.google('')),
      throwsFormatException,
    );
    expect(adapter.requests, isEmpty);
    adapter.incomplete = true;
    await expectLater(
      repository.loginWithProvider(google),
      throwsFormatException,
    );
    expect(await store.read(), isNull);
  });
  test(
    'local logout removes device using old bearer before revocation',
    () async {
      await repository.loginWithProvider(google);
      await repository.logout();
      expect(await store.read(), isNull);
      await adapter.revoked.future.timeout(const Duration(seconds: 3));
      final deletion = adapter.requests[1];
      expect(deletion.method, 'DELETE');
      expect(deletion.path, endsWith('/devices'));
      expect(deletion.data, {'token': 'device'});
      expect(deletion.headers['Authorization'], 'Bearer access');
    },
  );
}
