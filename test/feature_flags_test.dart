import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/config/feature_flags.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/features/cabinet/repositories/api_wallet_repository.dart';
import 'package:vidsell/features/new_listing/repositories/api_promotion_repository.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';

void main() {
  test('loads the three public flags from /features', () async {
    final adapter = _FeatureFlagsAdapter({
      'paymentsEnabled': true,
      'walletEnabled': true,
      'promotionsEnabled': true,
    });
    final (client, dio) = _createClient(adapter);
    final flags = FeatureFlags(client, forceMonetizationOff: false);
    addTearDown(() {
      flags.dispose();
      client.dispose();
      dio.close(force: true);
    });

    await flags.refresh();

    expect(adapter.paths, ['/features']);
    expect(flags.paymentsEnabled, isTrue);
    expect(flags.walletEnabled, isTrue);
    expect(flags.promotionsEnabled, isTrue);
  });

  test(
    'fails closed for an unknown response shape and forced-off mode',
    () async {
      final adapter = _FeatureFlagsAdapter({'walletEnabled': true});
      final (client, dio) = _createClient(adapter);
      final flags = FeatureFlags(client, forceMonetizationOff: false);
      addTearDown(() {
        flags.dispose();
        client.dispose();
        dio.close(force: true);
      });

      await flags.refresh();
      expect(flags.paymentsEnabled, isFalse);
      expect(flags.walletEnabled, isFalse);
      expect(flags.promotionsEnabled, isFalse);

      adapter.response = {
        'paymentsEnabled': true,
        'walletEnabled': true,
        'promotionsEnabled': true,
      };
      final forcedOff = FeatureFlags(client);
      addTearDown(forcedOff.dispose);
      await forcedOff.refresh();
      expect(forcedOff.paymentsEnabled, isFalse);
      expect(forcedOff.walletEnabled, isFalse);
      expect(forcedOff.promotionsEnabled, isFalse);
    },
  );

  test(
    'disabled repositories do not request wallet or promotion endpoints',
    () async {
      final adapter = _FeatureFlagsAdapter({});
      final (client, dio) = _createClient(adapter);
      final flags = FeatureFlags.forTesting();
      addTearDown(() {
        flags.dispose();
        client.dispose();
        dio.close(force: true);
      });

      await expectLater(
        ApiWalletRepository(client, featureFlags: flags).fetchWallet(),
        throwsStateError,
      );
      await expectLater(
        ApiWalletRepository(client, featureFlags: flags).fetchTransactions(),
        throwsStateError,
      );
      await expectLater(
        ApiPromotionRepository(client, featureFlags: flags).fetchPackages(),
        throwsStateError,
      );
      expect(adapter.paths, isEmpty);
    },
  );

  test(
    'MONETIZATION_DISABLED triggers refresh and a safe localized message',
    () async {
      final adapter = _FeatureFlagsAdapter({
        'code': 'MONETIZATION_DISABLED',
        'message': 'MONETIZATION_DISABLED',
      })..statusCode = 403;
      final (client, dio) = _createClient(adapter);
      var refreshRequested = false;
      client.onMonetizationDisabled = () => refreshRequested = true;
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });

      final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
      try {
        await client.get('/wallet/balance');
        fail('Expected a 403 API exception.');
      } on ApiException catch (error) {
        expect(error.code, 'MONETIZATION_DISABLED');
        expect(
          l10n.localizedApiError(error),
          'Bu özellik şu anda kullanılamıyor',
        );
        expect(l10n.localizedApiError(error), isNot(contains(error.code!)));
      }
      expect(refreshRequested, isTrue);
    },
  );
}

(ApiClient, Dio) _createClient(_FeatureFlagsAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'));
  dio.httpClientAdapter = adapter;
  final client = ApiClient(
    config: const AppConfig(
      apiBaseUrl: 'https://api.example.test/api/v1',
      useMockBackend: false,
    ),
    dio: dio,
  );
  return (client, dio);
}

class _FeatureFlagsAdapter implements HttpClientAdapter {
  _FeatureFlagsAdapter(this.response);

  Map<String, dynamic> response;
  final paths = <String>[];
  int statusCode = 200;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.path);
    return ResponseBody.fromString(
      jsonEncode(response),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
