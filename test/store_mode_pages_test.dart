import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/cabinet/pages/business_edit_profile_page.dart';
import 'package:vidsell/features/cabinet/pages/business_dashboard_page.dart';
import 'package:vidsell/features/cabinet/pages/business_listings_page.dart';
import 'package:vidsell/features/cabinet/pages/business_profile_page.dart';
import 'package:vidsell/features/cabinet/pages/business_settings_page.dart';
import 'package:vidsell/features/cabinet/pages/business_statistics_page.dart';
import 'package:vidsell/features/cabinet/pages/wallet_page.dart';
import 'package:vidsell/features/cabinet/repositories/mock_wallet_repository.dart';
import 'package:vidsell/features/cabinet/repositories/status_count_repository.dart';
import 'package:vidsell/features/cabinet/repositories/user_listing_repository.dart';
import 'package:vidsell/features/cabinet/repositories/wallet_repository.dart';
import 'package:vidsell/features/cabinet/widgets/store_status_banner.dart';
import 'package:vidsell/features/discover/models/store_draft.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/features/discover/utils/store_availability.dart';
import 'package:vidsell/features/home/page/store_page.dart';
import 'package:vidsell/features/home/repositories/home_repository.dart';
import 'package:vidsell/features/home/repositories/mock_home_repository.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/common/page_response.dart';
import 'package:vidsell/models/enums/product_status.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/product/status_count.dart';
import 'package:vidsell/models/store/my_store.dart';
import 'package:vidsell/models/store/public_store_profile.dart';
import 'package:vidsell/models/store/store_statistics.dart';

void main() {
  testWidgets(
    'all store panel menu pages build with an APPLICATION StoreResponse',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = _applicationStore();
      const draft = StoreDraft(
        phoneNumber: '+994501234567',
        storeName: 'Application Store',
        city: 'Bakı',
        address: 'Nizami küçəsi',
        logoPath: r'C:\store\logo.jpg',
        bannerPath: r'C:\store\banner.jpg',
        email: 'store@example.com',
        mainPhone: '+994501234567',
        additionalPhones: ['+994501111111'],
        shortNumber: '1234',
        openDays: ['Bazar ertəsi'],
        openingTime: '09:00',
        closingTime: '18:00',
      );
      final pages = <(String, Widget)>[
        (
          'Mağaza profili',
          BusinessProfilePage.owner(store: store, draft: draft),
        ),
        ('Cüzdan', const WalletPage()),
        ('İstatistikler', const BusinessStatisticsPage()),
        ('Profili düzenle', BusinessEditProfilePage(store: store)),
        ('Ayarlar', BusinessSettingsPage(store: store)),
      ];

      for (final (name, page) in pages) {
        await _pumpPage(
          tester,
          page,
          businessRepository: _TestBusinessRepository(myStore: store),
        );
        expect(tester.takeException(), isNull, reason: name);
      }
    },
  );

  testWidgets('dashboard handles nullable store logo and banner URLs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _applicationStore();
    const draft = StoreDraft(
      phoneNumber: '+994501234567',
      logoPath: r'C:\store\logo.jpg',
      bannerPath: r'C:\store\banner.jpg',
    );
    await _pumpPage(
      tester,
      BusinessDashboardPage(store: store),
      businessRepository: _TestBusinessRepository(myStore: store, draft: draft),
    );

    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    expect(find.text('Onay bekliyor'), findsOneWidget);
    expect(find.text(l10n.storeProfile), findsWidgets);
    expect(
      tester
          .widgetList<Image>(find.byType(Image))
          .where((image) => image.image is FileImage),
      hasLength(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('owner profile shows local media and draft contact details', (
    tester,
  ) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    const draft = StoreDraft(
      phoneNumber: '+994501234567',
      city: 'Bakı',
      address: 'Nizami küçəsi',
      logoPath: r'C:\store\logo.jpg',
      bannerPath: r'C:\store\banner.jpg',
      email: 'store@example.com',
      mainPhone: '+994501234567',
      additionalPhones: ['+994501111111'],
      shortNumber: '1234',
      openDays: ['Bazar ertəsi'],
      openingTime: '09:00',
      closingTime: '18:00',
    );
    await _pumpPage(
      tester,
      BusinessProfilePage.owner(store: _applicationStore(), draft: draft),
    );

    expect(find.text('Bakı, Nizami küçəsi'), findsOneWidget);
    expect(find.text('+994501234567'), findsOneWidget);
    expect(find.text('+994501111111'), findsOneWidget);
    expect(find.text('store@example.com'), findsOneWidget);
    expect(find.text('1234'), findsOneWidget);
    expect(find.text('Bazar ertəsi · 09:00-18:00'), findsOneWidget);
    expect(find.text(l10n.edit), findsOneWidget);
    expect(find.text(l10n.myStore), findsOneWidget);
    expect(
      tester
          .widgetList<Image>(find.byType(Image))
          .where((image) => image.image is FileImage),
      hasLength(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('owner profile shows address from store when draft is absent', (
    tester,
  ) async {
    final store = MyStore.fromJson({
      ..._storeResponse,
      'city': 'Kadıköy',
      'address': 'Moda Mah. 12. Sok.',
    });
    await _pumpPage(tester, BusinessProfilePage.owner(store: store));

    expect(find.text('Kadıköy, Moda Mah. 12. Sok.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'profile edit shows design fields and full schedule in API mode',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
      await _pumpPage(
        tester,
        BusinessEditProfilePage(store: _applicationStore()),
      );

      expect(find.text(l10n.searchCity), findsOneWidget);
      expect(find.text(l10n.businessEditAddress), findsOneWidget);
      expect(find.text(l10n.password), findsNothing);
      expect(find.text(l10n.storeTitleLabel), findsOneWidget);
      expect(find.text(l10n.open247), findsOneWidget);
      expect(find.text(l10n.selectWorkDays), findsOneWidget);
      expect(find.text(l10n.generalSchedule), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
      expect(find.text(l10n.storeFieldsSavedLocallyNote), findsOneWidget);
      final exception = tester.takeException();
      expect(exception, isNull, reason: exception?.toString());
    },
  );

  testWidgets('business settings matches the inactive-store actions', (
    tester,
  ) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    await _pumpPage(
      tester,
      BusinessSettingsPage(store: _store(status: 'INACTIVE')),
    );

    expect(find.text(l10n.storeEnableAgain), findsOneWidget);
    expect(find.text(l10n.storeVisibleDescription), findsOneWidget);
    expect(find.text(l10n.storeEnableAction), findsOneWidget);
    expect(find.text(l10n.storeProfilePreviewTitle), findsOneWidget);
    expect(find.text(l10n.storeVisibilityHelp), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.byType(OutlinedButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'store listings page loads personal listing statuses and status counts',
    (tester) async {
      final listings = _TestUserListingRepository();
      final counts = _TestStatusCountRepository();
      await _pumpPage(
        tester,
        const BusinessListingsPage(),
        listingRepository: listings,
        statusCountRepository: counts,
      );

      final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
      expect(find.text(l10n.activeListingsCount(1)), findsOneWidget);
      expect(find.text('Owned active listing'), findsOneWidget);
      expect(
        listings.statuses,
        containsAll([
          ProductStatus.active,
          ProductStatus.sold,
          ProductStatus.underReview,
          ProductStatus.inactive,
          ProductStatus.rejected,
        ]),
      );
      expect(listings.statuses, isNot(contains(ProductStatus.pendingPayment)));
      expect(counts.called, isTrue);
    },
  );

  testWidgets('statistics shows approval guidance for 400, 403, and 404', (
    tester,
  ) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    for (final status in [400, 403, 404]) {
      await _pumpPage(
        tester,
        BusinessStatisticsPage(key: ValueKey(status)),
        businessRepository: _TestBusinessRepository(
          statisticsError: ApiException('Unavailable', statusCode: status),
        ),
      );
      expect(find.text(l10n.storeAvailableAfterApproval), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('statistics shows three charts and reloads the selected range', (
    tester,
  ) async {
    final repository = _TestBusinessRepository();
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    await _pumpPage(
      tester,
      const BusinessStatisticsPage(),
      businessRepository: repository,
    );

    expect(find.text(l10n.storeStatsViews), findsWidgets);
    expect(find.text(l10n.storeStatsCalls), findsWidgets);
    expect(find.text(l10n.messages), findsWidgets);
    expect(find.byType(CustomPaint).evaluate().length, greaterThanOrEqualTo(3));
    expect(repository.statisticsRanges, ['7d']);

    await tester.tap(find.text(l10n.lastThirtyDays));
    await tester.pumpAndSettle();
    expect(repository.statisticsRanges, ['7d', '30d']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'unavailable public store profiles use the individual seller shell',
    (tester) async {
      final authBloc = AuthBloc();
      addTearDown(authBloc.close);
      final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
      for (final status in [400, 403, 404]) {
        await tester.pumpWidget(
          _testApp(
            StorePage(
              key: ValueKey(status),
              storeName: 'Store',
              sellerFullName: 'Seller full name',
              sellerId: 'store-1',
              sellerType: SellerType.store,
            ),
            businessRepository: _TestBusinessRepository(
              publicStoreError: status == 404
                  ? null
                  : ApiException('Unavailable', statusCode: status),
            ),
            homeRepository: MockHomeRepository(),
            childProviders: [BlocProvider<AuthBloc>.value(value: authBloc)],
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Seller full name'), findsOneWidget);
        expect(find.text(l10n.individualSellerLabel), findsOneWidget);
        expect(find.text(l10n.storeAvailableAfterApproval), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );

  test('400, 403, and 404 are recognized as store approval restrictions', () {
    for (final status in [400, 403, 404]) {
      expect(
        isStoreUnavailableUntilApproved(
          ApiException('Unavailable', statusCode: status),
        ),
        isTrue,
      );
    }
    expect(
      isStoreUnavailableUntilApproved(
        const ApiException('Server error', statusCode: 500),
      ),
      isFalse,
    );
  });

  testWidgets(
    'store status banner uses backend labels and localized fallbacks',
    (tester) async {
      final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
      final statuses = <(String, String)>[
        ('APPLICATION', l10n.storeStatusApplication),
        ('ACTIVE', l10n.storeApproved),
        ('INACTIVE', l10n.storeStatusInactive),
        ('SUSPENDED', l10n.storeStatusSuspended),
        ('REJECTED', l10n.storeStatusRejected),
      ];

      for (final (status, fallback) in statuses) {
        await tester.pumpWidget(
          _testApp(
            StoreStatusBanner(
              store: _store(
                status: status,
                rejectionReason: status == 'REJECTED'
                    ? 'Missing documents'
                    : null,
              ),
            ),
          ),
        );
        if (status == 'REJECTED') {
          expect(find.text('$fallback: Missing documents'), findsOneWidget);
        } else {
          expect(find.text(fallback), findsOneWidget, reason: status);
        }
      }

      await tester.pumpWidget(
        _testApp(
          StoreStatusBanner(
            store: _store(status: 'APPLICATION', statusLabel: 'In review'),
          ),
        ),
      );
      expect(find.text('In review'), findsOneWidget);
    },
  );

  test('store response resolves relative logo and banner URLs', () {
    final store = MyStore.fromJson({
      ..._storeResponse,
      'logoUrl': '/media/store-logo.png',
      'bannerUrl': 'media/store-banner.png',
    }, mediaOrigin: 'https://api.example.test/api/v1');

    expect(store.logoUrl, 'https://api.example.test/media/store-logo.png');
    expect(store.bannerUrl, 'https://api.example.test/media/store-banner.png');
  });

  test('store response formats the documented working-hours array', () {
    final store = MyStore.fromJson({
      ..._storeResponse,
      'workingHours': [
        {'day': 'Monday', 'opens': '09:00', 'closes': '18:00'},
      ],
    });

    expect(store.workingHoursDisplay, 'Monday · 09:00-18:00');
  });
}

Future<void> _pumpPage(
  WidgetTester tester,
  Widget page, {
  _TestBusinessRepository? businessRepository,
  _TestUserListingRepository? listingRepository,
  _TestStatusCountRepository? statusCountRepository,
}) async {
  await tester.pumpWidget(
    _testApp(
      page,
      businessRepository: businessRepository,
      listingRepository: listingRepository,
      statusCountRepository: statusCountRepository,
    ),
  );
  await tester.pumpAndSettle();
}

Widget _testApp(
  Widget page, {
  _TestBusinessRepository? businessRepository,
  HomeRepository? homeRepository,
  _TestUserListingRepository? listingRepository,
  _TestStatusCountRepository? statusCountRepository,
  List<BlocProvider<dynamic>> childProviders = const [],
}) {
  final localizedApp = MaterialApp(
    locale: const Locale('tr'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: page,
  );
  return ScreenUtilInit(
    designSize: const Size(375, 812),
    builder: (_, _) => MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AppConfig>.value(
          value: const AppConfig(useMockBackend: false),
        ),
        RepositoryProvider<BusinessRepository>.value(
          value: businessRepository ?? _TestBusinessRepository(),
        ),
        RepositoryProvider<HomeRepository>.value(
          value: homeRepository ?? MockHomeRepository(),
        ),
        RepositoryProvider<UserListingRepository>.value(
          value: listingRepository ?? _TestUserListingRepository(),
        ),
        RepositoryProvider<StatusCountRepository>.value(
          value: statusCountRepository ?? _TestStatusCountRepository(),
        ),
        RepositoryProvider<WalletRepository>.value(
          value: MockWalletRepository.instance,
        ),
      ],
      child: childProviders.isEmpty
          ? localizedApp
          : MultiBlocProvider(providers: childProviders, child: localizedApp),
    ),
  );
}

MyStore _applicationStore() => MyStore.fromJson(
  _storeResponse,
  mediaOrigin: 'https://api.example.test/api/v1',
);

const _storeResponse = <String, dynamic>{
  'id': 'store-1',
  'name': 'Application Store',
  'category': 'ELECTRONICS',
  'slogan': 'Everyday goods',
  'description': 'A test store',
  'logoUrl': null,
  'bannerUrl': null,
  'open24Hours': false,
  'workingHours': <Map<String, dynamic>>[],
  'open': false,
  'opensAt': null,
  'closesAt': null,
  'status': 'APPLICATION',
  'statusLabel': 'Onay bekliyor',
  'latitude': null,
  'longitude': null,
  'createdAt': '2026-11-12T10:00:00Z',
  'updatedAt': '2026-11-12T10:00:00Z',
};

MyStore _store({
  required String status,
  String? statusLabel,
  String? rejectionReason,
}) => MyStore(
  id: 'store-1',
  name: 'Application Store',
  category: 'ELECTRONICS',
  description: 'A test store',
  phone: '',
  workingHours: '',
  status: status,
  statusLabel: statusLabel,
  rejectionReason: rejectionReason,
  isOpen: false,
);

class _TestBusinessRepository implements BusinessRepository {
  _TestBusinessRepository({
    this.statisticsError,
    this.publicStoreError,
    this.myStore,
    this.draft,
  });

  final Object? statisticsError;
  final Object? publicStoreError;
  final MyStore? myStore;
  final StoreDraft? draft;
  final statisticsRanges = <String>[];

  @override
  StoreDraft? get currentDraft => draft;

  @override
  Future<StoreStatistics> fetchMyStoreStatistics({String range = '7d'}) async {
    statisticsRanges.add(range);
    if (statisticsError case final error?) throw error;
    return StoreStatistics(
      views: 1,
      calls: 2,
      messages: 3,
      listings: 1,
      followers: 1,
      series: [
        DailyPoint(date: DateTime(2026, 1, 1), views: 4, calls: 2, messages: 1),
        DailyPoint(date: DateTime(2026, 1, 2), views: 6, calls: 3, messages: 2),
      ],
    );
  }

  @override
  Future<PublicStoreProfile?> fetchPublicStore(String sellerId) async {
    if (publicStoreError case final error?) throw error;
    return null;
  }

  @override
  Future<PageResponse<Product>> fetchPublicStoreProductPage(
    String sellerId, {
    int page = 1,
    int size = 20,
  }) async => PageResponse(
    items: const [],
    page: page - 1,
    size: size,
    totalElements: 0,
    totalPages: 0,
    last: true,
  );

  @override
  Future<MyStore?> fetchMyStore() async => myStore;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestUserListingRepository implements UserListingRepository {
  final statuses = <ProductStatus?>[];

  @override
  Future<List<Product>> fetchMyListings({ProductStatus? status}) async {
    statuses.add(status);
    return status == ProductStatus.active
        ? const [
            Product(id: 'active-1', title: 'Owned active listing', price: 5),
          ]
        : const [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestStatusCountRepository implements StatusCountRepository {
  bool called = false;

  @override
  Future<List<StatusCount>> fetchStatusCounts() async {
    called = true;
    return const [StatusCount(status: ProductStatus.active, count: 1)];
  }
}
