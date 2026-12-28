import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/auth/models/auth_session.dart';
import 'package:vidsell/features/auth/social_identity.dart';
import 'package:vidsell/features/auth/repositories/auth_repository.dart';
import 'package:vidsell/models/auth/auth_response.dart';
import 'package:vidsell/models/auth/login_request.dart';
import 'package:vidsell/models/auth/register_request.dart';
import 'package:vidsell/models/auth/reset_password_request.dart';
import 'package:vidsell/models/auth/reset_token_response.dart';
import 'package:vidsell/models/auth/send_otp_request.dart';
import 'package:vidsell/models/auth/verify_otp_request.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({
    required ApiClient client,
    required SessionStore sessionStore,
    this.unregisterDevice,
  }) : _client = client,
       _sessionStore = sessionStore;

  final ApiClient _client;
  final SessionStore _sessionStore;
  final Future<void> Function(AuthSession)? unregisterDevice;
  int _generation = 0;

  @override
  Future<AuthSession> loginWithProvider(SocialCredential credential) async {
    final version = ++_generation;
    final path = switch (credential.provider) {
      SocialProvider.google => '/auth/google',
      SocialProvider.apple => '/auth/apple',
    };
    final session = await _authenticate(path, credential.payload());
    if (session.accessToken.isEmpty ||
        session.refreshToken.isEmpty ||
        session.user.id.trim().isEmpty) {
      throw const FormatException('Incomplete authentication response');
    }
    await _sessionStore.mutate(() async {
      if (version != _generation) throw StateError('Sign-in superseded');
      await _sessionStore.write(session);
    });
    return session;
  }

  @override
  Stream<void> get onSessionExpired => _client.onSessionExpired;

  @override
  Future<void> sendOtp(SendOtpRequest request) async {
    await _client.post('/auth/send-registration-otp', data: request.toJson());
  }

  @override
  Future<ResetTokenResponse> verifyOtp(VerifyOtpRequest request) async {
    final data = await _client.post('/auth/verify-otp', data: request.toJson());
    if (data is! Map<String, dynamic>) {
      throw StateError('Invalid OTP verification response.');
    }
    final response = ResetTokenResponse.fromJson(data);
    if (response.resetToken.isEmpty) {
      throw StateError('OTP verification response has no reset token.');
    }
    return response;
  }

  @override
  Future<AuthSession> register(RegisterRequest request) async {
    final session = await _authenticate('/auth/register', request.toJson());
    final user = session.user.copyWith(
      identifier: session.user.identifier.isEmpty
          ? '${request.countryCode}${request.phoneNumber}'
          : session.user.identifier,
      name: session.user.name.isEmpty ? request.fullName : session.user.name,
      email: session.user.email.isEmpty ? request.email : session.user.email,
      phoneNumber: session.user.phoneNumber.isEmpty
          ? request.phoneNumber
          : session.user.phoneNumber,
    );
    final registeredSession = session.copyWith(user: user);
    await _sessionStore.mutate(() => _sessionStore.write(registeredSession));
    return registeredSession;
  }

  @override
  Future<AuthSession> login(LoginRequest request) async {
    final session = await _authenticate('/auth/login', request.toJson());
    await _sessionStore.mutate(() => _sessionStore.write(session));
    return session;
  }

  @override
  Future<void> requestPasswordReset(SendOtpRequest request) async {
    await _client.post('/auth/forgot-password', data: request.toJson());
  }

  @override
  Future<void> resetPassword(ResetPasswordRequest request) async {
    await _client.post('/auth/reset-password', data: request.toJson());
  }

  @override
  Future<AuthSession?> restoreSession() => _sessionStore.read();

  @override
  Future<void> logout() async {
    _generation++;
    final previous = await _sessionStore.mutate(() async {
      final session = await _sessionStore.read();
      await _sessionStore.clear();
      return session;
    });
    if (previous != null) unawaited(_revoke(previous));
  }

  Future<void> _revoke(AuthSession previous) async {
    try {
      await unregisterDevice
          ?.call(previous)
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      debugPrint('Could not remove device before remote logout.');
    }
    try {
      await _client.revokeSession(previous);
    } on ApiException {
      debugPrint('Remote logout unavailable. Local session cleared.');
    }
  }

  Future<AuthSession> _authenticate(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final data = await _client.post(path, data: payload);
    if (data is! Map<String, dynamic>) {
      throw StateError('Invalid authentication response.');
    }
    final session = AuthSession.fromAuthResponse(
      AuthResponse.fromJson(data, mediaOrigin: _client.mediaOrigin),
    );
    return session;
  }
}
