import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vidsell/core/config/feature_flags.dart';
import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/cabinet/pages/cabinet_page.dart';
import 'package:vidsell/features/cabinet/repositories/mock_profile_repository.dart';
import 'package:vidsell/features/cabinet/repositories/mock_status_count_repository.dart';
import 'package:vidsell/features/cabinet/repositories/status_count_repository.dart';
import 'package:vidsell/features/cabinet/repositories/user_listing_repository.dart';
import 'package:vidsell/features/cabinet/widgets/inactive_listing_card.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/features/discover/repositories/mock_business_repository.dart';
import 'package:vidsell/features/discover/bloc/favorites_cubit.dart';
import 'package:vidsell/features/discover/repositories/mock_engagement_repository.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/enums/product_status.dart';
import 'package:vidsell/models/product/product.dart';

void main() {
  testWidgets('ACTIVE listing offers deactivate and delete actions', (
    tester,
  ) async {
    final repository = _ListingRepository(ProductStatus.active);
    await _pumpCabinet(tester, repository);

    await tester.tap(find.byType(InactiveListingCard).first);
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));

    expect(find.text(l10n.pauseListing), findsOneWidget);
    expect(find.byIcon(Icons.pause_circle_outline), findsOneWidget);
    expect(find.text(l10n.listingBoostButton), findsOneWidget);
    expect(find.text(l10n.delete), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);

    await tester.tap(find.text(l10n.pauseListing));
    await tester.pumpAndSettle();
    expect(repository.deactivateCalls, 1);
    expect(repository.activateCalls, 0);
    expect(find.text(l10n.listingDeactivatedSuccess), findsOneWidget);
  });

  testWidgets('promotion action is hidden when promotions are disabled', (
    tester,
  ) async {
    final repository = _ListingRepository(ProductStatus.active);
    await _pumpCabinet(tester, repository, promotionsEnabled: false);

    await tester.tap(find.byType(InactiveListingCard).first);
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));

    expect(find.text(l10n.listingBoostButton), findsNothing);
  });

  testWidgets('INACTIVE listing offers activate and confirms deletion', (
    tester,
  ) async {
    final repository = _ListingRepository(ProductStatus.inactive);
    await _pumpCabinet(tester, repository);
    await tester.ensureVisible(find.byType(Tab).at(2));
    await tester.tap(find.byType(Tab).at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(InactiveListingCard).first);
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));

    expect(find.text(l10n.activate), findsOneWidget);
    expect(find.byIcon(Icons.play_circle_outline), findsOneWidget);

    await tester.tap(find.text(l10n.delete));
    await tester.pumpAndSettle();
    expect(repository.deleteCalls, 0);
    expect(find.text(l10n.confirmDeleteListingTitle), findsOneWidget);

    await tester.tap(find.text(l10n.cancel));
    await tester.pumpAndSettle();
    expect(repository.deleteCalls, 0);

    await tester.tap(find.byType(InactiveListingCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.activate));
    await tester.pumpAndSettle();
    expect(repository.activateCalls, 1);
    expect(repository.deactivateCalls, 0);
    ScaffoldMessenger.of(
      tester.element(find.byType(CabinetPage)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(Tab).at(0));
    await tester.tap(find.byType(Tab).at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(InactiveListingCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.delete));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, l10n.delete).last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));
    expect(repository.deleteCalls, 1);
    expect(find.text(l10n.listingDeletedSuccess), findsOneWidget);
  });

  testWidgets('ACTIVE listing can be confirmed as sold', (tester) async {
    final repository = _ListingRepository(ProductStatus.active);
    await _pumpCabinet(tester, repository);
    await tester.tap(find.byType(InactiveListingCard).first);
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));

    await tester.tap(find.text(l10n.markListingSold));
    await tester.pumpAndSettle();
    expect(find.text(l10n.confirmMarkListingSold), findsOneWidget);
    await tester.tap(
      find.widgetWithText(TextButton, l10n.markListingSold).last,
    );
    await tester.pumpAndSettle();

    expect(repository.markSoldCalls, 1);
    expect(repository.status, ProductStatus.sold);
    expect(find.text(l10n.listingMarkedSold), findsOneWidget);
  });

  testWidgets('UNDER_REVIEW listing shows moderation status and promotion', (
    tester,
  ) async {
    final repository = _ListingRepository(ProductStatus.underReview);
    await _pumpCabinet(tester, repository);
    await tester.ensureVisible(find.byType(Tab).at(4));
    await tester.tap(find.byType(Tab).at(4));
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    expect(find.text(l10n.underReviewListingStatus), findsOneWidget);

    await tester.tap(find.byType(InactiveListingCard).first);
    await tester.pumpAndSettle();
    expect(find.text(l10n.listingBoostButton), findsOneWidget);
    expect(find.text(l10n.activate), findsNothing);
    expect(find.text(l10n.markListingSold), findsNothing);
  });
}

Future<void> _pumpCabinet(
  WidgetTester tester,
  _ListingRepository repository, {
  bool promotionsEnabled = true,
}) async {
  final flags = FeatureFlags.forTesting(
    paymentsEnabled: true,
    walletEnabled: true,
    promotionsEnabled: promotionsEnabled,
  );
  addTearDown(flags.dispose);
  tester.view.physicalSize = const Size(375, 812);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, child) => ChangeNotifierProvider<FeatureFlags>.value(
        value: flags,
        child: RepositoryProvider<BusinessRepository>.value(
          value: MockBusinessRepository.instance,
          child: RepositoryProvider<UserListingRepository>.value(
            value: repository,
            child: RepositoryProvider<StatusCountRepository>.value(
              value: MockStatusCountRepository(),
              child: BlocProvider<FavoritesCubit>(
                create: (_) => FavoritesCubit(
                  MockEngagementRepository(
                    sessionStore: InMemorySessionStore(),
                  ),
                ),
                child: MaterialApp(
                  locale: const Locale('tr'),
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: CabinetPage(profileRepository: MockProfileRepository()),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _ListingRepository implements UserListingRepository {
  _ListingRepository(this.status);

  ProductStatus status;
  int activateCalls = 0;
  int deactivateCalls = 0;
  int markSoldCalls = 0;
  int deleteCalls = 0;

  Product get _listing => Product(
    id: 'listing-1',
    title: 'Test listing',
    price: 100,
    status: status,
    sellerId: 'seller-1',
  );

  @override
  Future<List<Product>> fetchMyListings({ProductStatus? status}) async {
    return status == null || status == this.status ? [_listing] : const [];
  }

  @override
  Future<void> activateListing(String listingId) async {
    activateCalls++;
    status = ProductStatus.active;
  }

  @override
  Future<void> deactivateListing(String listingId) async {
    deactivateCalls++;
    status = ProductStatus.inactive;
  }

  @override
  Future<void> markListingSold(String listingId) async {
    markSoldCalls++;
    status = ProductStatus.sold;
  }

  @override
  Future<void> deleteListing(String listingId) async {
    deleteCalls++;
  }
}
