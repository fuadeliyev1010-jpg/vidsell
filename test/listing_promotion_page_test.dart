import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:vidsell/core/config/feature_flags.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/core/pager/app_router.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/features/cabinet/repositories/wallet_repository.dart';
import 'package:vidsell/features/new_listing/repositories/promotion_repository.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/common/api_error.dart';
import 'package:vidsell/models/enums/promotion_type.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/promotion/promotion_package.dart';
import 'package:vidsell/models/promotion/promotion_purchase.dart';
import 'package:vidsell/models/wallet/top_up_intent.dart';
import 'package:vidsell/models/wallet/top_up_request.dart';
import 'package:vidsell/models/wallet/wallet_balance.dart';
import 'package:vidsell/models/wallet/wallet_transaction.dart';

void main() {
  testWidgets('package options use response labels and prices', (tester) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    final promotions = _FakePromotionRepository(_catalog());
    final wallet = _FakeWalletRepository(balance: 20);
    await _pumpListing(tester, promotions, wallet);

    expect(find.text('Test listing'), findsOneWidget);
    expect(find.text(l10n.freeListingLimit), findsNothing);
    expect(find.text('PULSUZ'), findsNothing);

    await tester.tap(find.text('Premium API'));
    await tester.tap(find.text(l10n.promotionContinue));
    await tester.pumpAndSettle();

    expect(find.text(l10n.planDays(5)), findsOneWidget);
    expect(find.text(l10n.planDays(15)), findsOneWidget);
    expect(find.text(l10n.planDays(30)), findsOneWidget);
    expect(find.text('5.00 ₼'), findsNWidgets(2));
    expect(find.text('10.00 ₼'), findsOneWidget);
    expect(find.text('18.00 ₼'), findsOneWidget);
    expect(
      find.text(l10n.promotionQuotaLimit('Premium API', 1, 2)),
      findsNothing,
    );

    await tester.tap(find.text(l10n.planDays(15)));
    await tester.tap(find.text(l10n.promotionPay));
    await tester.pumpAndSettle();

    expect(promotions.requests, hasLength(1));
    expect(promotions.requests.single.productId, 'product-1');
    expect(promotions.requests.single.packageCode, 'PREMIUM_15');
    expect(promotions.requests.single.requestKey, matches(_uuidPattern));
    expect(wallet.fetchCalls, 2);
    expect(find.text(l10n.listingModerationTitle), findsNWidgets(2));
    expect(find.text('Premium API'), findsOneWidget);
    expect(find.text('7.50 ₼'), findsOneWidget);
    expect(find.text('MODERASİYADA'), findsOneWidget);
    expect(find.text(l10n.listingModerationMyListings), findsOneWidget);
    expect(find.text(l10n.listingModerationHome), findsOneWidget);
  });

  testWidgets('wallet balance below package price blocks purchase', (
    tester,
  ) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    final promotions = _FakePromotionRepository(_catalog());
    final wallet = _FakeWalletRepository(balance: 2);
    await _pumpListing(tester, promotions, wallet);

    await tester.tap(find.text(l10n.promotionContinue));
    await tester.pumpAndSettle();

    expect(find.text(l10n.promotionInsufficientBalance), findsOneWidget);
    expect(find.text(l10n.topUpBalance), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, l10n.promotionPay),
          )
          .onPressed,
      isNull,
    );
    expect(promotions.requests, isEmpty);
  });

  testWidgets('boost label is built from repeat and interval fields', (
    tester,
  ) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    final promotions = _FakePromotionRepository(_catalog());
    final wallet = _FakeWalletRepository(balance: 20);
    await _pumpListing(tester, promotions, wallet);

    await tester.tap(find.text('Boost API'));
    await tester.tap(find.text(l10n.promotionContinue));
    await tester.pumpAndSettle();

    expect(find.text(l10n.boostPackageLabel(3, 8)), findsOneWidget);
    expect(find.text(l10n.boostPackageLabel(9, 8)), findsOneWidget);
    expect(find.text(l10n.boostPackageLabel(15, 8)), findsOneWidget);
    expect(find.text('2.00 ₼'), findsNWidgets(2));
  });

  testWidgets('insufficient-balance response maps to localized UI', (
    tester,
  ) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    final promotions = _FakePromotionRepository(_catalog(), failPurchase: true);
    final wallet = _FakeWalletRepository(balance: 20);
    await _pumpListing(tester, promotions, wallet);

    await tester.tap(find.text(l10n.promotionContinue));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.promotionPay));
    await tester.pumpAndSettle();

    expect(promotions.requests, hasLength(1));
    expect(find.text(l10n.promotionInsufficientBalance), findsOneWidget);
    expect(find.text('ERROR_WALLET_INSUFFICIENT_BALANCE'), findsNothing);
    expect(find.text(l10n.topUpBalance), findsOneWidget);
    expect(promotions.requests.single.requestKey, matches(_uuidPattern));
  });

  testWidgets('purchase retry reuses its idempotency key', (tester) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    final promotions = _FakePromotionRepository(
      _catalog(),
      failFirstPurchase: true,
    );
    final wallet = _FakeWalletRepository(balance: 20);
    await _pumpListing(tester, promotions, wallet);

    await tester.tap(find.text(l10n.promotionContinue));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.promotionPay));
    await tester.pumpAndSettle();
    final firstRequestKey = promotions.requests.single.requestKey;
    await tester.tap(find.text(l10n.promotionPay));
    await tester.pumpAndSettle();

    expect(promotions.requests, hasLength(2));
    expect(promotions.requests.last.requestKey, firstRequestKey);
  });

  testWidgets('posting without a service sends a moderation summary', (
    tester,
  ) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    final promotions = _FakePromotionRepository(_catalog());
    final wallet = _FakeWalletRepository(balance: 20);
    await _pumpListing(tester, promotions, wallet);

    await tester.tap(find.text(l10n.postOnly));
    await tester.pumpAndSettle();

    expect(find.text(l10n.promotionNoService), findsOneWidget);
    expect(find.text('0.00 ₼'), findsOneWidget);
    expect(find.text('MODERASİYADA'), findsOneWidget);
    expect(find.text(l10n.listingSuccessDescription), findsOneWidget);
    expect(promotions.requests, isEmpty);
  });
}

final _uuidPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

Future<void> _pumpListing(
  WidgetTester tester,
  _FakePromotionRepository promotions,
  _FakeWalletRepository wallet,
) async {
  final flags = FeatureFlags.forTesting(
    paymentsEnabled: true,
    walletEnabled: true,
    promotionsEnabled: true,
  );
  addTearDown(flags.dispose);
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => context.goToListingPromotion(
              product: const Product(
                id: 'product-1',
                title: 'Test listing',
                price: 250,
                currency: 'AZN',
                city: 'Baku',
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
      routedPageRoute(),
      listingPromotionRoute(),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, _) => ChangeNotifierProvider<FeatureFlags>.value(
        value: flags,
        child: MultiRepositoryProvider(
          providers: [
            RepositoryProvider<PromotionRepository>.value(value: promotions),
            RepositoryProvider<WalletRepository>.value(value: wallet),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

PromotionCatalog _catalog() => const PromotionCatalog(
  freeQuotaConfigured: false,
  packages: [
    PromotionPackage(
      code: 'VIP_5',
      service: PromotionType.vip,
      name: 'VIP API',
      durationDays: 5,
      price: 3,
      currency: 'AZN',
    ),
    PromotionPackage(
      code: 'VIP_15',
      service: PromotionType.vip,
      name: 'VIP API',
      durationDays: 15,
      price: 6,
      currency: 'AZN',
    ),
    PromotionPackage(
      code: 'VIP_30',
      service: PromotionType.vip,
      name: 'VIP API',
      durationDays: 30,
      price: 9,
      currency: 'AZN',
    ),
    PromotionPackage(
      code: 'PREMIUM_5',
      service: PromotionType.premium,
      name: 'Premium API',
      durationDays: 5,
      price: 5,
      currency: 'AZN',
    ),
    PromotionPackage(
      code: 'PREMIUM_15',
      service: PromotionType.premium,
      name: 'Premium API',
      durationDays: 15,
      price: 10,
      currency: 'AZN',
    ),
    PromotionPackage(
      code: 'PREMIUM_30',
      service: PromotionType.premium,
      name: 'Premium API',
      durationDays: 30,
      price: 18,
      currency: 'AZN',
    ),
    PromotionPackage(
      code: 'BOOST_3',
      service: PromotionType.boost,
      name: 'Boost API',
      repeatCount: 3,
      intervalHours: 8,
      price: 2,
      currency: 'AZN',
    ),
    PromotionPackage(
      code: 'BOOST_9',
      service: PromotionType.boost,
      name: 'Boost API',
      repeatCount: 9,
      intervalHours: 8,
      price: 5,
      currency: 'AZN',
    ),
    PromotionPackage(
      code: 'BOOST_15',
      service: PromotionType.boost,
      name: 'Boost API',
      repeatCount: 15,
      intervalHours: 8,
      price: 8,
      currency: 'AZN',
    ),
  ],
);

class _FakePromotionRepository implements PromotionRepository {
  _FakePromotionRepository(
    this.catalog, {
    this.failPurchase = false,
    this.failFirstPurchase = false,
  });

  final PromotionCatalog catalog;
  final bool failPurchase;
  final bool failFirstPurchase;
  int _purchaseCalls = 0;
  final requests =
      <({String productId, String packageCode, String requestKey})>[];

  @override
  Future<PromotionCatalog> fetchPackages() async => catalog;

  @override
  Future<PromotionPurchase> purchaseProduct({
    required String productId,
    required String packageCode,
    required String requestKey,
  }) async {
    requests.add((
      productId: productId,
      packageCode: packageCode,
      requestKey: requestKey,
    ));
    _purchaseCalls++;
    if (failPurchase) {
      throw const ApiException(
        'Insufficient balance',
        statusCode: 400,
        apiError: ApiError(code: 'ERROR_WALLET_INSUFFICIENT_BALANCE'),
      );
    }
    if (failFirstPurchase && _purchaseCalls == 1) {
      throw const ApiException('Temporary failure', statusCode: 500);
    }
    return PromotionPurchase(
      id: 'purchase-1',
      productId: productId,
      packageCode: packageCode,
      status: 'WAITING_REVIEW',
      amount: packageCode == 'PREMIUM_15' ? 7.5 : 3,
      currency: 'AZN',
    );
  }

  @override
  Future<PromotionPurchase> fetchPurchase(String purchaseId) async =>
      throw UnimplementedError();
}

class _FakeWalletRepository implements WalletRepository {
  _FakeWalletRepository({required double balance})
    : _wallet = WalletBalance(balance: balance, currency: 'AZN');

  final WalletBalance _wallet;
  int fetchCalls = 0;

  @override
  Future<WalletBalance> fetchWallet() async {
    fetchCalls++;
    return _wallet;
  }

  @override
  Future<List<WalletTransaction>> fetchTransactions() async =>
      const <WalletTransaction>[];

  @override
  Future<WalletTransaction> topUp({
    required double amount,
    required String cardholderName,
    required String cardNumber,
    required int expiryMonth,
    required int expiryYear,
    required String cvv,
  }) async => throw UnimplementedError();

  @override
  Future<WalletTransaction> topUpWithPaymentToken({
    required double amount,
    required String paymentToken,
  }) async => throw UnimplementedError();

  @override
  Future<TopUpIntent> createTopUpIntent({
    required TopUpRequest request,
  }) async => throw UnimplementedError();

  @override
  Future<TopUpIntent> fetchTopUpIntent(String id) async =>
      throw UnimplementedError();

  @override
  Future<TopUpIntent> confirmTopUp(String id) async =>
      throw UnimplementedError();

  @override
  Future<WalletTransaction> refund(RefundRequest request) async =>
      throw UnimplementedError();
}
