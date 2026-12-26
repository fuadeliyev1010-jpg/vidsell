import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:vidsell/features/auth/models/auth_session.dart';

abstract interface class SessionStore {
  Future<AuthSession?> read();

  Future<void> write(AuthSession session);

  Future<void> clear();
}

/// Serialize read-modify-write operations without holding a lock during HTTP.
extension SessionMutations on SessionStore {
  static final _pending = Expando<Future<void>>();

  Future<T> mutate<T>(Future<T> Function() action) {
    final result = (_pending[this] ?? Future<void>.value()).then(
      (_) => action(),
    );
    _pending[this] = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<bool> updateIfCurrent(
    AuthSession original,
    AuthSession? replacement,
  ) => mutate(() async {
    final current = await read();
    if (current == null ||
        current.user.id != original.user.id ||
        current.accessToken != original.accessToken ||
        current.refreshToken != original.refreshToken) {
      return false;
    }
    if (replacement == null) {
      await clear();
    } else {
      await write(replacement.copyWith(user: current.user));
    }
    return true;
  });
}

class InMemorySessionStore implements SessionStore {
  AuthSession? _session;

  @override
  Future<AuthSession?> read() async => _session;

  @override
  Future<void> write(AuthSession session) async {
    _session = session;
  }

  @override
  Future<void> clear() async {
    _session = null;
  }
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _sessionKey = 'vidsell.auth.session';
  final FlutterSecureStorage _storage;

  @override
  Future<AuthSession?> read() async {
    final value = await _storage.read(key: _sessionKey);
    if (value == null || value.isEmpty) return null;
    try {
      return AuthSession.fromJson(jsonDecode(value) as Map<String, dynamic>);
    } on FormatException {
      await clear();
      return null;
    } on TypeError {
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(AuthSession session) =>
      _storage.write(key: _sessionKey, value: jsonEncode(session.toJson()));

  @override
  Future<void> clear() => _storage.delete(key: _sessionKey);
}
