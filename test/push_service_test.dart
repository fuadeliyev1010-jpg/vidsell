import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/features/auth/models/auth_session.dart';
import 'package:vidsell/features/auth/repositories/device_repository.dart';
import 'package:vidsell/features/cabinet/repositories/mock_settings_repository.dart';
import 'package:vidsell/features/notifications/push_service.dart';
import 'package:vidsell/features/notifications/push_transport.dart';
import 'package:vidsell/models/user/user.dart';

class _Transport implements PushTransport {
  @override
  DevicePlatform get platform => DevicePlatform.android;
  final refresh = StreamController<String>.broadcast(sync: true);
  final messages = StreamController<PushEvent>.broadcast(sync: true);
  final taps = StreamController<PushEvent>.broadcast(sync: true);
  PushAccess access = PushAccess.allowed;
  String? current = 'one';
  PushEvent? launch;
  int requests = 0, deleted = 0;
  @override
  Future<void> initialize() async {}
  @override
  Future<PushAccess> permission({bool request = false}) async {
    if (request) requests++;
    return access;
  }

  @override
  Future<String?> token() async => current;
  @override
  Future<void> deleteToken() async {
    deleted++;
  }

  @override
  Stream<String> get rotations => refresh.stream;
  @override
  Stream<PushEvent> get foreground => messages.stream;
  @override
  Stream<PushEvent> get opened => taps.stream;
  @override
  Future<PushEvent?> initial() async => launch;
}

class _Devices implements DeviceRepository, TokenCache {
  final log = <String>[];
  final saved = <String, String?>{};
  @override
  Future<String?> read(String user) async => saved[user];
  @override
  Future<void> save(String user, String? token) async {
    saved[user] = token;
  }

  @override
  Future<void> register({
    required String token,
    required DevicePlatform platform,
  }) async {
    log.add('add ${platform.name} $token');
  }

  @override
  Future<void> unregister({required String token}) async {
    log.add('remove $token');
  }
}

void main() {
  late _Transport transport;
  late _Devices devices;
  late MockSettingsRepository settings;
  late PushService push;
  setUp(() {
    transport = _Transport();
    devices = _Devices();
    settings = MockSettingsRepository();
    push = PushService(
      transport,
      devices,
      settings,
      devices,
      removeAfterLogout: (session, token) async {
        devices.log.add('logout ${session.user.id} $token');
      },
    );
  });
  tearDown(() async {
    push.dispose();
    await transport.messages.close();
    await transport.taps.close();
    await transport.refresh.close();
  });
  test(
    'requests permission only on opt in and leaves account settings unchanged on denial',
    () async {
      transport.access = PushAccess.pending;
      await push.bind('a');
      expect(transport.requests, 0);
      transport.access = PushAccess.blocked;
      await push.sync(preference: true);
      expect(transport.requests, 1);
      expect(push.enabled, isFalse);
      expect(devices.log, isEmpty);
      expect((await settings.fetchSettings()).notificationsEnabled, isTrue);
    },
  );
  test(
    'registers once, replaces rotated token and removes it on opt out',
    () async {
      await push.bind('a');
      await push.sync();
      transport.refresh.add('two');
      await push.sync(preference: false);
      expect(devices.log, [
        'add android one',
        'remove one',
        'add android two',
        'remove two',
      ]);
      expect(devices.saved['a'], isNull);
      expect(transport.deleted, 1);
      expect((await settings.fetchSettings()).notificationsEnabled, isFalse);
    },
  );
  test(
    'retries missing token and removes registration on OS revocation',
    () async {
      transport.current = null;
      await push.bind('a');
      expect(push.failed, isTrue);
      transport.current = 'one';
      await push.sync();
      expect(push.failed, isFalse);
      transport.access = PushAccess.blocked;
      await push.sync();
      expect(devices.log, ['add android one', 'remove one']);
    },
  );
  test('logout uses captured account and ignores later refresh', () async {
    await push.bind('a');
    await push.unregister(
      const AuthSession(
        accessToken: 'old',
        refreshToken: 'r',
        user: User(id: 'a'),
      ),
    );
    await push.bind(null);
    transport.refresh.add('two');
    await push.sync();
    expect(transport.deleted, 1);
    expect(devices.log, ['add android one', 'logout a one']);
  });
  test(
    'delivers cold start once and filters messages for other users',
    () async {
      const event = PushEvent(messageId: '1', recipientId: 'a');
      transport.launch = event;
      final received = <bool>[];
      push.events.listen((delivery) => received.add(delivery.open));
      await push.bind('a');
      transport.taps.add(event);
      transport.messages.add(event);
      transport.messages.add(event);
      await push.bind('b');
      transport.taps.add(event);
      transport.messages.add(event);
      await Future<void>.delayed(Duration.zero);
      expect(received, [true, false]);
    },
  );
  test('discards malformed destination IDs', () {
    final event = PushEvent.fromData({
      'id': '123',
      'conversationId': '../other',
      'productId': 'p_1',
    });
    expect(event.notificationId, '123');
    expect(event.productId, 'p_1');
    expect(event.conversationId, isNull);
  });
}
