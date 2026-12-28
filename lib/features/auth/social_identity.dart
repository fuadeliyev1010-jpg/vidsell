import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:vidsell/models/auth/google_sign_in_request.dart';

enum SocialProvider { google, apple }

class SocialCredential {
  const SocialCredential.google(this.idToken)
    : provider = SocialProvider.google,
      authorizationCode = null,
      nonce = null;
  const SocialCredential.apple(
    this.idToken, {
    required this.authorizationCode,
    required this.nonce,
  }) : provider = SocialProvider.apple;
  final SocialProvider provider;
  final String idToken;
  final String? authorizationCode, nonce;
  Map<String, dynamic> payload() {
    if (idToken.trim().isEmpty) {
      throw const FormatException('Missing identity token');
    }
    if (provider == SocialProvider.google) {
      return GoogleSignInRequest(idToken: idToken).toJson();
    }
    if (authorizationCode?.isNotEmpty != true || nonce?.isNotEmpty != true) {
      throw const FormatException('Incomplete Apple credentials');
    }
    return {
      'identityToken': idToken,
      'authorizationCode': authorizationCode,
      'nonce': nonce,
    };
  }
}

abstract interface class SocialIdentity {
  bool supported(SocialProvider provider);
  Future<SocialCredential?> authenticate(SocialProvider provider);
  Future<void> signOut();
}

class NativeSocialIdentity implements SocialIdentity {
  static const serverId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const iosId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
  static const appleEnabled = bool.fromEnvironment('ENABLE_APPLE_LOGIN');
  static const servicesId = String.fromEnvironment('APPLE_SERVICE_ID');
  static const redirect = String.fromEnvironment('APPLE_REDIRECT_URI');
  static Future<void>? _googleReady;
  bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;
  @override
  bool supported(SocialProvider provider) {
    if (kIsWeb || (!_ios && defaultTargetPlatform != TargetPlatform.android)) {
      return false;
    }
    if (provider == SocialProvider.google) {
      return serverId.endsWith('.apps.googleusercontent.com') &&
          (!_ios || iosId.endsWith('.apps.googleusercontent.com'));
    }
    final url = Uri.tryParse(redirect);
    return appleEnabled &&
        (_ios ||
            (servicesId.isNotEmpty &&
                url != null &&
                url.scheme == 'https' &&
                url.host.isNotEmpty));
  }

  String _random() {
    final rng = Random.secure();
    return base64UrlEncode(
      List.generate(32, (_) => rng.nextInt(256)),
    ).replaceAll('=', '');
  }

  @override
  Future<SocialCredential?> authenticate(SocialProvider provider) async {
    if (!supported(provider)) {
      throw UnsupportedError('Provider is not configured');
    }
    if (provider == SocialProvider.google) {
      final google = GoogleSignIn.instance;
      try {
        await (_googleReady ??= google.initialize(
          clientId: _ios ? iosId : null,
          serverClientId: serverId,
        ));
        final account = await google.authenticate();
        final token = account.authentication.idToken;
        if (token == null || token.isEmpty) {
          throw const FormatException('Missing Google identity token');
        }
        return SocialCredential.google(token);
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) return null;
        rethrow;
      }
    }
    final state = _random(), nonce = _random();
    try {
      final result = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        state: state,
        nonce: nonce,
        webAuthenticationOptions: _ios
            ? null
            : WebAuthenticationOptions(
                clientId: servicesId,
                redirectUri: Uri.parse(redirect),
              ),
      );
      if (result.state != state || result.identityToken?.isNotEmpty != true) {
        throw const FormatException('Invalid Apple response');
      }
      return SocialCredential.apple(
        result.identityToken!,
        authorizationCode: result.authorizationCode,
        nonce: nonce,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    if (_googleReady == null) return;
    try {
      await _googleReady;
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      debugPrint('Provider sign-out unavailable');
    }
  }
}
