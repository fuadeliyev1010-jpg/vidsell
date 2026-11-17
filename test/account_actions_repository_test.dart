import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/auth/models/auth_session.dart';
import 'package:vidsell/features/auth/repositories/api_device_repository.dart';
import 'package:vidsell/features/auth/repositories/device_repository.dart';
import 'package:vidsell/features/cabinet/repositories/api_account_actions_repository.dart';
import 'package:vidsell/models/user/user.dart';

void main() {
  test(
    'uses the account action and device OpenAPI request contracts',
    () async {
      final adapter = _AccountActionAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'));
      dio.httpClientAdapter = adapter;
      final sessionStore = InMemorySessionStore();
      await sessionStore.write(
        const AuthSession(
          accessToken: 'test-access-token',
          refreshToken: 'test-refresh-token',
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
      );
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });

      final account = ApiAccountActionsRepository(client, sessionStore);
      final devices = ApiDeviceRepository(client);
      await account.changePassword(
        currentPassword: 'current-secret',
        newPassword: 'new-secret-123',
      );
      expect(await sessionStore.read(), isNull);
      await sessionStore.write(
        const AuthSession(
          accessToken: 'test-access-token',
          refreshToken: 'test-refresh-token',
          user: User(id: 'user-1'),
        ),
      );
      await account.requestPhoneChange(
        currentPassword: 'current-secret',
        countryCode: '+994',
        phoneNumber: '505005050',
      );
      await account.confirmPhoneChange(code: '123456');
      await devices.register(token: 'push-token', platform: DevicePlatform.ios);
      await devices.unregister(token: 'push-token');
      await account.deleteAccount(currentPassword: 'current-secret');
      expect(await sessionStore.read(), isNull);

      expect(
        adapter.requests.map((request) => (request.method, request.path)),
        [
          ('POST', '/users/me/password'),
          ('POST', '/users/me/phone/otp'),
          ('POST', '/users/me/phone/confirm'),
          ('PUT', '/devices'),
          ('DELETE', '/devices'),
          ('DELETE', '/users/me'),
        ],
      );
      expect(adapter.requests[0].data, {
        'currentPassword': 'current-secret',
        'newPassword': 'new-secret-123',
      });
      expect(adapter.requests[1].data, {
        'currentPassword': 'current-secret',
        'countryCode': '+994',
        'phoneNumber': '505005050',
      });
      expect(adapter.requests[2].data, {'code': '123456'});
      expect(adapter.requests[3].data, {
        'token': 'push-token',
        'platform': 'IOS',
      });
      expect(adapter.requests[4].data, {'token': 'push-token'});
      expect(adapter.requests[5].data, {'currentPassword': 'current-secret'});
    },
  );
}

class _AccountActionAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      '',
      204,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
