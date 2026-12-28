import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:vidsell/features/auth/models/auth_session.dart';
import 'package:vidsell/features/auth/repositories/device_repository.dart';
import 'package:vidsell/features/cabinet/repositories/settings_repository.dart';
import 'package:vidsell/features/notifications/push_transport.dart';

abstract interface class TokenCache {
  Future<String?> read(String user);
  Future<void> save(String user, String? token);
}

class SecureTokenCache implements TokenCache {
  const SecureTokenCache(this.origin);
  final String origin;
  static const _storage = FlutterSecureStorage();
  String _key(String user) => 'vidsell.fcm.$origin.$user';
  @override
  Future<String?> read(String user) => _storage.read(key: _key(user));
  @override
  Future<void> save(String user, String? token) =>
      _storage.write(key: _key(user), value: token);
}

class PushService extends ChangeNotifier {
  PushService(
    this.transport,
    this.devices,
    this.settings,
    this.cache, {
    required this.removeAfterLogout,
  });
  final PushTransport transport;
  final DeviceRepository devices;
  final SettingsRepository settings;
  final TokenCache cache;
  final Future<void> Function(AuthSession, String) removeAfterLogout;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  final _events = StreamController<({PushEvent event, bool open})>.broadcast();
  Stream<({PushEvent event, bool open})> get events => _events.stream;
  final _seen = <String>{};
  String? _user;
  String? _registered;
  String? get user => _user;
  bool _initialized = false, _disposed = false, _initialChecked = false;
  bool enabled = false, busy = false, failed = false;
  PushAccess access = PushAccess.pending;
  Timer? _retry;
  int _attempts = 0;
  Future<void> _queue = Future.value();

  Future<void> _enqueue(Future<void> Function() work) {
    final future = _queue.then((_) async {
      if (!_disposed) await work();
    });
    _queue = future.catchError((Object _) {});
    return future;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool _current(String user) => !_disposed && _user == user;

  Future<void> bind(String? user) {
    if (_disposed || user == _user) return _queue;
    final previous = _user;
    _user = user;
    _registered = null;
    enabled = false;
    busy = false;
    failed = false;
    access = PushAccess.pending;
    _seen.clear();
    _attempts = 0;
    _retry?.cancel();
    _notify();
    if (user == null) {
      if (previous == null) return _queue;
      return _enqueue(() async {
        if (_initialized) {
          try {
            await transport.deleteToken();
          } catch (_) {
            debugPrint('FCM token cleanup unavailable');
          }
        }
      });
    }
    return sync();
  }

  void _deliver(PushEvent event, bool open) {
    final id = _user;
    if (_disposed || id == null || !event.forUser(id) || (!open && !enabled)) {
      return;
    }
    final key = event.messageId ?? event.notificationId;
    if (key != null) {
      if (!_seen.add('$open:$key')) return;
      if (_seen.length > 100) _seen.remove(_seen.first);
    }
    _events.add((event: event, open: open));
  }

  Future<void> _start() async {
    if (!_initialized) {
      await transport.initialize();
      if (_disposed) return;
      _initialized = true;
      _subscriptions.addAll([
        transport.foreground.listen((e) => _deliver(e, false)),
        transport.opened.listen((e) => _deliver(e, true)),
        transport.rotations.listen((token) {
          if (enabled && token.isNotEmpty) unawaited(sync(rotated: token));
        }, onError: (Object _) => _scheduleRetry()),
      ]);
    }
    if (!_initialChecked) {
      final initial = await transport.initial();
      _initialChecked = true;
      if (initial != null) _deliver(initial, true);
    }
  }

  void _scheduleRetry() {
    if (_disposed ||
        _user == null ||
        _attempts >= 3 ||
        _retry?.isActive == true) {
      return;
    }
    final delay = const [3, 15, 60][_attempts++];
    _retry = Timer(Duration(seconds: delay), () => unawaited(sync()));
  }

  Future<void> sync({bool? preference, String? rotated}) {
    final id = _user;
    if (id == null || _disposed) return Future.value();
    return _enqueue(() async {
      if (!_current(id)) return;
      busy = true;
      failed = false;
      _notify();
      try {
        await _start();
        if (!_current(id)) return;
        final permission = await transport.permission(
          request: preference == true,
        );
        if (!_current(id)) return;
        access = permission;
        final previous = await cache.read(id);
        if (!_current(id)) return;
        final allowed = permission == PushAccess.allowed;
        final wants = preference == null || (preference && !allowed)
            ? (await settings.fetchSettings()).notificationsEnabled
            : (await settings.updateSettings(
                notificationsEnabled: preference,
              )).notificationsEnabled;
        if (!_current(id)) return;
        enabled = allowed && wants;
        if (!enabled) {
          _registered = null;
          if (previous != null) {
            await devices.unregister(token: previous);
            await cache.save(id, null);
            await transport.deleteToken();
          }
        } else {
          final next = rotated ?? await transport.token();
          if (!_current(id)) return;
          if (next == null || next.isEmpty) {
            throw StateError('Waiting for push token');
          }
          if (previous != null && previous != next) {
            await devices.unregister(token: previous);
            await cache.save(id, null);
          }
          if (!_current(id)) return;
          if (_registered != next) {
            await cache.save(id, next);
            if (!_current(id)) return;
            await devices.register(token: next, platform: transport.platform);
            if (_current(id)) _registered = next;
          }
        }
        _attempts = 0;
        _retry?.cancel();
      } catch (_) {
        if (_current(id)) {
          failed = true;
          _scheduleRetry();
        }
      } finally {
        if (_current(id)) {
          busy = false;
          _notify();
        }
      }
    });
  }

  // Local logout has already completed. Only the captured session may
  // authorize this removal, even if another user has signed in since.
  Future<void> unregister(AuthSession previous) => _enqueue(() async {
    final id = previous.user.id;
    final token = await cache.read(id);
    if (token == null) return;
    await removeAfterLogout(previous, token);
    await cache.save(id, null);
  });

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    unawaited(_events.close());
    super.dispose();
  }
}
