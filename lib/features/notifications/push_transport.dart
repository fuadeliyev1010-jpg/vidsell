import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:vidsell/features/auth/repositories/device_repository.dart';

class PushEvent {
  const PushEvent({
    this.messageId,
    this.notificationId,
    this.conversationId,
    this.productId,
    this.recipientId,
    this.title,
    this.body,
  });
  final String? messageId,
      notificationId,
      conversationId,
      productId,
      recipientId,
      title,
      body;
  factory PushEvent.fromData(
    Map<String, dynamic> data, {
    String? messageId,
    String? title,
    String? body,
  }) {
    String? id(String key) {
      final value = data[key];
      return value is String &&
              RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(value)
          ? value
          : null;
    }

    return PushEvent(
      messageId: messageId,
      notificationId: id('notificationId') ?? id('id'),
      conversationId: id('conversationId'),
      productId: id('productId'),
      recipientId: data['recipientId']?.toString(),
      title: title ?? data['title']?.toString(),
      body: body ?? data['body']?.toString(),
    );
  }
  factory PushEvent.fromMessage(RemoteMessage message) => PushEvent.fromData(
    message.data,
    messageId: message.messageId,
    title: message.notification?.title,
    body: message.notification?.body,
  );
  bool forUser(String id) => recipientId == null || recipientId == id;
}

enum PushAccess { pending, allowed, blocked }

abstract interface class PushTransport {
  DevicePlatform get platform;
  Future<void> initialize();
  Future<PushAccess> permission({bool request = false});
  Future<String?> token();
  Future<void> deleteToken();
  Stream<String> get rotations;
  Stream<PushEvent> get foreground;
  Stream<PushEvent> get opened;
  Future<PushEvent?> initial();
}

class FirebasePushTransport implements PushTransport {
  static bool get supported =>
      const bool.fromEnvironment('ENABLE_PUSH') &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);
  @override
  DevicePlatform get platform => defaultTargetPlatform == TargetPlatform.iOS
      ? DevicePlatform.ios
      : DevicePlatform.android;
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;
  @override
  Future<void> initialize() async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    // Foreground messages use the in-app banner on both platforms.
    if (platform == DevicePlatform.ios) {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );
    }
  }

  @override
  Future<PushAccess> permission({bool request = false}) async {
    final settings = request
        ? await _messaging.requestPermission()
        : await _messaging.getNotificationSettings();
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized ||
      AuthorizationStatus.provisional => PushAccess.allowed,
      AuthorizationStatus.notDetermined => PushAccess.pending,
      AuthorizationStatus.denied ||
      AuthorizationStatus.deniedPermanently => PushAccess.blocked,
    };
  }

  @override
  Future<String?> token() async {
    if (platform == DevicePlatform.ios &&
        await _messaging.getAPNSToken() == null) {
      return null;
    }
    await _messaging.setAutoInitEnabled(true);
    // /devices expects FCM registration tokens. Switching to register()
    // changes the send target to an installation ID and needs server support.
    // ignore: deprecated_member_use
    return _messaging.getToken();
  }

  @override
  Future<void> deleteToken() async {
    await _messaging.setAutoInitEnabled(false);
    // Token-mode counterpart of getToken().
    // ignore: deprecated_member_use
    await _messaging.deleteToken();
  }

  @override
  Future<PushEvent?> initial() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : PushEvent.fromMessage(message);
  }

  @override
  // onRegistered emits installation IDs instead of the tokens used by /devices.
  // ignore: deprecated_member_use
  Stream<String> get rotations => _messaging.onTokenRefresh;
  @override
  Stream<PushEvent> get foreground =>
      FirebaseMessaging.onMessage.map(PushEvent.fromMessage);
  @override
  Stream<PushEvent> get opened =>
      FirebaseMessaging.onMessageOpenedApp.map(PushEvent.fromMessage);
}
