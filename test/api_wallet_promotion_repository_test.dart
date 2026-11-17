import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/features/cabinet/repositories/api_wallet_repository.dart';
import 'package:vidsell/features/new_listing/repositories/api_promotion_repository.dart';
import 'package:vidsell/models/enums/payment_method.dart';
import 'package:vidsell/models/promotion/promotion_package.dart';
import 'package:vidsell/models/wallet/top_up_request.dart';

void main() {
  test('promotion packages require backend price and currency fields', () {
    expect(
      () => PromotionCatalog.fromJson({
        'freeQuotaConfigured': false,
        'packages': [
          {'code': 'VIP_5', 'service': 'VIP', 'name': 'VIP', 'durationDays': 5},
        ],
      }),
      throwsFormatException,
    );
  });

  test('wallet repository uses documented balance and top-up routes', () async {
    final adapter = _WalletPromotionAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api'));
    dio.httpClientAdapter = adapter;
    final client = ApiClient(
      config: const AppConfig(
        apiBaseUrl: 'https://api.example.test/api',
        useMockBackend: false,
      ),
      dio: dio,
    );
    addTearDown(() {
      client.dispose();
      dio.close(force: true);
    });

    final repository = ApiWalletRepository(client);
    final balance = await repository.fetchWallet();
    final transactions = await repository.fetchTransactions();
    final intent = await repository.createTopUpIntent(
      request: TopUpRequest(
        amount: 25,
        paymentMethod: PaymentMethod.fromCode('CARD'),
      ),
    );
    final pending = await repository.fetchTopUpIntent(intent.id);
    final completed = await repository.confirmTopUp(intent.id);

    expect(balance.balance, 12.5);
    expect(balance.currency, 'TRY');
    expect(transactions.single.id, 'transaction-1');
    expect(intent.invoiceNumber, 'INV-123456');
    expect(intent.methodLabel, 'Card');
    expect(intent.statusLabel, 'Pending');
    expect(pending.status, 'PENDING');
    expect(completed.status, 'COMPLETED');

    expect(adapter.requests.map((request) => request.path), [
      '/wallet/balance',
      '/wallet/transactions',
      '/wallet/top-up',
      '/wallet/top-up/intent-1',
      '/wallet/top-up/intent-1/confirm',
    ]);
    expect(adapter.requests[1].queryParameters, {'page': 1, 'size': 20});
    expect(adapter.requests[2].data, {'amount': 25, 'paymentMethod': 'CARD'});
  });

  test('promotion repository uses package and purchase endpoints', () async {
    final adapter = _WalletPromotionAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api'));
    dio.httpClientAdapter = adapter;
    final client = ApiClient(
      config: const AppConfig(
        apiBaseUrl: 'https://api.example.test/api',
        useMockBackend: false,
      ),
      dio: dio,
    );
    addTearDown(() {
      client.dispose();
      dio.close(force: true);
    });

    final repository = ApiPromotionRepository(client);
    final catalog = await repository.fetchPackages();
    final purchase = await repository.purchaseProduct(
      productId: 'product-1',
      packageCode: 'VIP_30',
      requestKey: 'b6f5939e-df1c-4c82-a5d1-000000000001',
    );
    final confirmed = await repository.fetchPurchase(purchase.id);

    expect(catalog.freeQuotaConfigured, isFalse);
    expect(catalog.packages.single.code, 'VIP_30');
    expect(catalog.packages.single.durationDays, 30);
    expect(purchase.id, 'purchase-1');
    expect(purchase.status, 'WAITING_REVIEW');
    expect(confirmed.amount, 12);
    expect(adapter.requests.map((request) => request.path), [
      '/promotions/packages',
      '/products/product-1/promotion-purchases',
      '/promotions/purchases/purchase-1',
    ]);
    expect(adapter.requests[1].data, {
      'packageCode': 'VIP_30',
      'requestKey': 'b6f5939e-df1c-4c82-a5d1-000000000001',
    });
  });

  test(
    'promotion repository preserves insufficient-wallet error code',
    () async {
      final adapter = _WalletPromotionAdapter()..failPromotion = true;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api'));
      dio.httpClientAdapter = adapter;
      final client = ApiClient(
        config: const AppConfig(
          apiBaseUrl: 'https://api.example.test/api',
          useMockBackend: false,
        ),
        dio: dio,
      );
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });

      await expectLater(
        ApiPromotionRepository(client).purchaseProduct(
          productId: 'product-1',
          packageCode: 'VIP_5',
          requestKey: 'c6f5939e-df1c-4c82-a5d1-000000000002',
        ),
        throwsA(
          isA<ApiException>().having(
            (error) => error.code,
            'code',
            'ERROR_WALLET_INSUFFICIENT_BALANCE',
          ),
        ),
      );
    },
  );

  test(
    'disabled mock top-up confirmation surfaces backend error code',
    () async {
      final adapter = _WalletPromotionAdapter()..failConfirmation = true;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api'));
      dio.httpClientAdapter = adapter;
      final client = ApiClient(
        config: const AppConfig(
          apiBaseUrl: 'https://api.example.test/api',
          useMockBackend: false,
        ),
        dio: dio,
      );
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });

      await expectLater(
        ApiWalletRepository(client).confirmTopUp('intent-1'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.code,
            'code',
            'ERROR_PAYMENT_MOCK_DISABLED',
          ),
        ),
      );
    },
  );
}

class _WalletPromotionAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  bool failPromotion = false;
  bool failConfirmation = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (failPromotion && options.path.endsWith('/promotion-purchases')) {
      return _response({
        'status': 400,
        'code': 'ERROR_WALLET_INSUFFICIENT_BALANCE',
        'messageKey': 'errors.wallet.insufficientBalance',
      }, status: 400);
    }
    if (failConfirmation && options.path.endsWith('/confirm')) {
      return _response({
        'status': 400,
        'code': 'ERROR_PAYMENT_MOCK_DISABLED',
        'messageKey': 'errors.payment.mockDisabled',
      }, status: 400);
    }

    final body = switch (options.path) {
      '/wallet/balance' => {'balance': 12.5, 'currency': 'TRY'},
      '/wallet/transactions' => {
        'items': [
          {
            'id': 'transaction-1',
            'amount': 5,
            'type': 'TOP_UP',
            'description': 'Wallet top up',
            'createdAt': '2026-09-21T10:00:00Z',
          },
        ],
        'page': 0,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
        'last': true,
      },
      '/i18n/enums' => {
        'paymentMethod': [
          {'code': 'CARD', 'label': 'Card'},
        ],
      },
      '/wallet/top-up' => _intent(status: 'PENDING'),
      '/wallet/top-up/intent-1' => _intent(status: 'PENDING'),
      '/wallet/top-up/intent-1/confirm' => _intent(status: 'COMPLETED'),
      '/promotions/packages' => {
        'freeQuotaConfigured': false,
        'packages': [
          {
            'code': 'VIP_30',
            'service': 'VIP',
            'name': 'VIP Package',
            'durationDays': 30,
            'price': 12,
            'currency': 'TRY',
          },
        ],
      },
      '/products/product-1/promotion-purchases' => {
        'purchaseId': 'purchase-1',
        'productId': 'product-1',
        'packageCode': 'VIP_30',
        'service': 'VIP',
        'status': 'WAITING_REVIEW',
        'amount': 12,
        'currency': 'TRY',
        'startsAt': '2026-09-22T00:00:00Z',
        'endsAt': '2026-10-22T00:00:00Z',
        'remainingRepeats': 0,
        'nextExecutionAt': null,
      },
      '/promotions/purchases/purchase-1' => {
        'id': 'purchase-1',
        'productId': 'product-1',
        'packageCode': 'VIP_30',
        'state': 'WAITING_REVIEW',
        'chargedAmount': 12,
        'currency': 'TRY',
        'repeats': 0,
        'repeatsDone': 0,
      },
      _ => <String, dynamic>{},
    };
    return _response(body);
  }

  Map<String, dynamic> _intent({required String status}) => {
    'id': 'intent-1',
    'amount': 25,
    'method': 'CARD',
    'methodLabel': 'Card',
    'status': status,
    'statusLabel': status == 'PENDING' ? 'Pending' : 'Completed',
    'invoiceNo': 'INV-123456',
    'createdAt': '2026-09-21T10:00:00Z',
  };

  ResponseBody _response(Map<String, dynamic> body, {int status = 200}) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}
