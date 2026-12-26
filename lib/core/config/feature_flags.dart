import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:vidsell/core/network/api_client.dart';

const bool kForceMonetizationOff = true;

class FeatureFlags extends ChangeNotifier {
  FeatureFlags(this._client, {bool? forceMonetizationOff})
    : _forceMonetizationOff = forceMonetizationOff ?? kForceMonetizationOff,
      _requestTimeout = const Duration(seconds: 3),
      _retryDelay = const Duration(seconds: 10);

  @visibleForTesting
  FeatureFlags.forTesting({
    bool paymentsEnabled = false,
    bool walletEnabled = false,
    bool promotionsEnabled = false,
    ApiClient? client,
    Duration requestTimeout = const Duration(seconds: 3),
    Duration retryDelay = const Duration(seconds: 10),
  }) : _client = client,
       _forceMonetizationOff = false,
       _requestTimeout = requestTimeout,
       _retryDelay = retryDelay,
       _paymentsEnabled = paymentsEnabled,
       _walletEnabled = walletEnabled,
       _promotionsEnabled = promotionsEnabled;

  final ApiClient? _client;
  final bool _forceMonetizationOff;
  final Duration _requestTimeout;
  final Duration _retryDelay;
  bool _paymentsEnabled = false;
  bool _walletEnabled = false;
  bool _promotionsEnabled = false;
  int _refreshVersion = 0;
  Timer? _retryTimer;

  bool get paymentsEnabled => !_forceMonetizationOff && _paymentsEnabled;
  bool get walletEnabled => !_forceMonetizationOff && _walletEnabled;
  bool get promotionsEnabled => !_forceMonetizationOff && _promotionsEnabled;

  static FeatureFlags? maybeOf(BuildContext context, {bool listen = false}) =>
      listen ? context.watch<FeatureFlags?>() : context.read<FeatureFlags?>();

  static bool paymentsEnabledFor(BuildContext context) =>
      maybeOf(context, listen: true)?.paymentsEnabled ?? false;

  static bool walletEnabledFor(BuildContext context) =>
      maybeOf(context, listen: true)?.walletEnabled ?? false;

  static bool promotionsEnabledFor(BuildContext context) =>
      maybeOf(context, listen: true)?.promotionsEnabled ?? false;

  Future<void> refresh() async {
    _retryTimer?.cancel();
    await _loadFlags(retryOnFailure: true);
  }

  Future<void> _loadFlags({required bool retryOnFailure}) async {
    final refreshVersion = ++_refreshVersion;
    var failed = false;
    try {
      final client = _client;
      if (client == null) {
        debugPrint('[FeatureFlags] No API client; retaining current flags.');
        return;
      }
      final response = await client.get('/features').timeout(_requestTimeout);
      if (refreshVersion != _refreshVersion) return;
      if (response is! Map<String, dynamic> ||
          response['paymentsEnabled'] is! bool ||
          response['walletEnabled'] is! bool ||
          response['promotionsEnabled'] is! bool) {
        debugPrint(
          '[FeatureFlags] Invalid /features response; disabling monetization.',
        );
        _setFlags(false, false, false);
        failed = true;
      } else {
        _setFlags(
          response['paymentsEnabled'] as bool,
          response['walletEnabled'] as bool,
          response['promotionsEnabled'] as bool,
        );
      }
    } catch (error) {
      if (refreshVersion != _refreshVersion) return;
      debugPrint(
        '[FeatureFlags] Failed to load /features; retaining current flags: $error',
      );
      failed = true;
    }
    if (failed && retryOnFailure) {
      _scheduleRetry(refreshVersion);
    } else if (!failed) {
      _retryTimer?.cancel();
      _retryTimer = null;
    }
  }

  void disableAll() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _refreshVersion++;
    _setFlags(false, false, false);
  }

  void _scheduleRetry(int refreshVersion) {
    _retryTimer?.cancel();
    _retryTimer = Timer(_retryDelay, () {
      if (refreshVersion != _refreshVersion) return;
      _retryTimer = null;
      unawaited(_loadFlags(retryOnFailure: false));
    });
  }

  void _setFlags(bool payments, bool wallet, bool promotions) {
    if (_paymentsEnabled == payments &&
        _walletEnabled == wallet &&
        _promotionsEnabled == promotions) {
      return;
    }
    _paymentsEnabled = payments;
    _walletEnabled = wallet;
    _promotionsEnabled = promotions;
    notifyListeners();
  }

  @visibleForTesting
  void setForTesting({
    bool paymentsEnabled = false,
    bool walletEnabled = false,
    bool promotionsEnabled = false,
  }) {
    _setFlags(paymentsEnabled, walletEnabled, promotionsEnabled);
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }
}
