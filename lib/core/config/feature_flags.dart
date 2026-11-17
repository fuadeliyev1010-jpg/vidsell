import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:vidsell/core/network/api_client.dart';

const bool kForceMonetizationOff = true;

class FeatureFlags extends ChangeNotifier {
  FeatureFlags(this._client, {bool? forceMonetizationOff})
    : _forceMonetizationOff = forceMonetizationOff ?? kForceMonetizationOff;

  @visibleForTesting
  FeatureFlags.forTesting({
    bool paymentsEnabled = false,
    bool walletEnabled = false,
    bool promotionsEnabled = false,
  }) : _client = null,
       _forceMonetizationOff = false,
       _paymentsEnabled = paymentsEnabled,
       _walletEnabled = walletEnabled,
       _promotionsEnabled = promotionsEnabled;

  final ApiClient? _client;
  final bool _forceMonetizationOff;
  bool _paymentsEnabled = false;
  bool _walletEnabled = false;
  bool _promotionsEnabled = false;
  int _refreshVersion = 0;

  bool get paymentsEnabled => !_forceMonetizationOff && _paymentsEnabled;
  bool get walletEnabled => !_forceMonetizationOff && _walletEnabled;
  bool get promotionsEnabled => !_forceMonetizationOff && _promotionsEnabled;

  static FeatureFlags? maybeOf(BuildContext context, {bool listen = false}) =>
      Provider.of<FeatureFlags?>(context, listen: listen);

  static bool paymentsEnabledFor(BuildContext context) =>
      maybeOf(context, listen: true)?.paymentsEnabled ?? false;

  static bool walletEnabledFor(BuildContext context) =>
      maybeOf(context, listen: true)?.walletEnabled ?? false;

  static bool promotionsEnabledFor(BuildContext context) =>
      maybeOf(context, listen: true)?.promotionsEnabled ?? false;

  Future<void> refresh() async {
    final refreshVersion = ++_refreshVersion;
    try {
      final client = _client;
      if (client == null) {
        debugPrint('[FeatureFlags] No API client; disabling monetization.');
        _setFlags(false, false, false);
        return;
      }
      final response = await client.get('/features');
      if (refreshVersion != _refreshVersion) return;
      if (response is! Map<String, dynamic> ||
          response['paymentsEnabled'] is! bool ||
          response['walletEnabled'] is! bool ||
          response['promotionsEnabled'] is! bool) {
        debugPrint(
          '[FeatureFlags] Invalid /features response; disabling monetization.',
        );
        _setFlags(false, false, false);
        return;
      }

      _setFlags(
        response['paymentsEnabled'] as bool,
        response['walletEnabled'] as bool,
        response['promotionsEnabled'] as bool,
      );
    } catch (error, stackTrace) {
      if (refreshVersion != _refreshVersion) return;
      debugPrint(
        '[FeatureFlags] Failed to load /features; disabling monetization: $error',
      );
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'feature flags',
          context: ErrorDescription('while loading /api/v1/features'),
        ),
      );
      _setFlags(false, false, false);
    }
  }

  void disableAll() {
    _refreshVersion++;
    _setFlags(false, false, false);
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
}
