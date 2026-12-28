import 'package:vidsell/features/discover/models/listing_filter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:vidsell/core/widgets/app_icon_button.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/auth/models/auth_session.dart';
import 'package:vidsell/features/discover/bloc/favorites_cubit.dart';
import 'package:vidsell/features/discover/bloc/following_cubit.dart';
import 'package:vidsell/features/discover/models/store_draft.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/features/discover/repositories/mock_engagement_repository.dart';
import 'package:vidsell/features/discover/widgets/product_card.dart';
import 'package:vidsell/features/home/page/store_page.dart';
import 'package:vidsell/features/home/repositories/home_repository.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/common/page_response.dart';
import 'package:vidsell/models/enums/feed_tab.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/store/my_store.dart';
import 'package:vidsell/models/store/public_store_profile.dart';
import 'package:vidsell/models/store/store_phone_number.dart';
import 'package:vidsell/models/store/store_statistics.dart';
import 'package:vidsell/models/user/user.dart';
import 'package:vidsell/models/video/feed_item.dart';

void main() {
  final visibilityUpdateInterval =
      VisibilityDetectorController.instance.updateInterval;

  setUp(() {
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  tearDown(() {
    VisibilityDetectorController.instance.updateInterval =
        visibilityUpdateInterval;
  });

  testWidgets('individual profile uses seller identity without store data', (
    tester,
  ) async {
    final following = FollowingCubit(MockEngagementRepository.instance);
    final favorites = FavoritesCubit(MockEngagementRepository.instance);
    addTearDown(following.close);
    addTearDown(favorites.close);
    await tester.pumpWidget(
      _app(
        const StorePage(
          storeName: 'Not a public seller name',
          sellerFullName: 'Real individual seller',
          sellerId: 'seller-1',
          sellerType: SellerType.individual,
        ),
        businessRepository: _TestBusinessRepository(),
        following: following,
        favorites: favorites,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Real individual seller'), findsOneWidget);
    expect(find.text('Bireysel satıcı'), findsOneWidget);
    expect(find.text('Not a public seller name'), findsNothing);
    expect(find.text('Kapalı'), findsNothing);
    expect(find.text('Elektronik'), findsNothing);
    expect(find.text('Bu kullanıcının tüm ilanları'), findsNothing);
  });

  testWidgets(
    'ACTIVE store shows localized profile, hours, stats, and image placeholder',
    (tester) async {
      final following = FollowingCubit(MockEngagementRepository.instance);
      final favorites = FavoritesCubit(MockEngagementRepository.instance);
      addTearDown(following.close);
      addTearDown(favorites.close);
      await tester.pumpWidget(
        _app(
          const StorePage(
            storeName: 'Store fallback',
            sellerFullName: 'Seller full name',
            sellerId: 'store-1',
            sellerType: SellerType.store,
          ),
          businessRepository: _TestBusinessRepository(
            profile: const PublicStoreProfile(
              sellerId: 'store-1',
              fullName: 'Seller full name',
              storeName: 'Real store name',
              storeStatus: 'ACTIVE',
              category: 'ELECTRONICS',
              description: 'Backend description',
              products: 4,
              views: 12,
              followers: 3,
              isOpen: false,
              opensAt: '10:00:00',
              closesAt: '18:00:00',
              workingHours: [
                {'day': 'MONDAY', 'opens': '09:00', 'closes': '18:00'},
              ],
            ),
            listings: const [
              Product(
                id: 'listing-1',
                title: 'Video-only listing',
                price: 250,
                currency: 'TRY',
              ),
            ],
          ),
          following: following,
          favorites: favorites,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Real store name · Elektronik'), findsOneWidget);
      expect(find.text('Backend description'), findsOneWidget);
      expect(find.text("Kapalı · Saat 10:00'de açılır"), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Bu kullanıcının tüm ilanları'), findsOneWidget);
      expect(find.byType(ProductCard), findsOneWidget);
      expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);

      final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
      expect(find.text(l10n.storeAddress), findsNothing);
      expect(find.text(l10n.phone), findsNothing);
      expect(find.text(l10n.email), findsNothing);

      await tester.ensureVisible(find.text(l10n.workHours));
      await tester.tap(find.text(l10n.workHours));
      await tester.pumpAndSettle();
      expect(find.text('Pazartesi'), findsOneWidget);
    },
  );

  testWidgets(
    'ACTIVE store shows only public contact fields and all categories',
    (tester) async {
      final following = FollowingCubit(MockEngagementRepository.instance);
      final favorites = FavoritesCubit(MockEngagementRepository.instance);
      addTearDown(following.close);
      addTearDown(favorites.close);
      await tester.pumpWidget(
        _app(
          const StorePage(
            storeName: 'Fallback',
            sellerId: 'store-1',
            sellerType: SellerType.store,
          ),
          businessRepository: _TestBusinessRepository(
            profile: const PublicStoreProfile(
              sellerId: 'store-1',
              storeName: 'Public store',
              storeStatus: 'ACTIVE',
              categories: ['ELECTRONICS', 'TRANSPORT'],
              city: 'Baku',
              address: 'Central district',
              contactEmail: 'contact@example.test',
              phoneNumbers: [
                StorePhoneNumber(countryCode: '+994', phoneNumber: '501234567'),
              ],
              shortNumber: '1234',
            ),
          ),
          following: following,
          favorites: favorites,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Public store · Elektronik, Araçlar'), findsOneWidget);
      expect(find.text('Baku, Central district'), findsOneWidget);
      expect(find.text('+994 501234567'), findsOneWidget);
      expect(find.text('contact@example.test'), findsOneWidget);
      expect(find.text('1234'), findsOneWidget);
    },
  );

  testWidgets('working-hour day names follow the app locale', (tester) async {
    final following = FollowingCubit(MockEngagementRepository.instance);
    final favorites = FavoritesCubit(MockEngagementRepository.instance);
    addTearDown(following.close);
    addTearDown(favorites.close);
    await tester.pumpWidget(
      _app(
        const StorePage(
          storeName: 'Store',
          sellerFullName: 'Seller',
          sellerId: 'store-1',
          sellerType: SellerType.store,
        ),
        businessRepository: _TestBusinessRepository(
          profile: const PublicStoreProfile(
            sellerId: 'store-1',
            storeName: 'Real store',
            storeStatus: 'ACTIVE',
            isOpen: true,
            workingHours: [
              {'day': 'MONDAY', 'opens': '09:00', 'closes': '18:00'},
            ],
          ),
        ),
        following: following,
        favorites: favorites,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Working hours'));
    await tester.tap(find.text('Working hours'));
    await tester.pumpAndSettle();

    expect(find.text('Monday'), findsOneWidget);
    expect(find.text('Pazartesi'), findsNothing);
  });

  testWidgets('APPLICATION store renders only the individual seller profile', (
    tester,
  ) async {
    final following = FollowingCubit(MockEngagementRepository.instance);
    final favorites = FavoritesCubit(MockEngagementRepository.instance);
    addTearDown(following.close);
    addTearDown(favorites.close);
    await tester.pumpWidget(
      _app(
        const StorePage(
          storeName: 'Previous store title',
          sellerFullName: 'Seller full name',
          sellerId: 'store-1',
          sellerType: SellerType.store,
        ),
        businessRepository: _TestBusinessRepository(
          profile: const PublicStoreProfile(
            sellerId: 'store-1',
            fullName: 'Seller full name',
            storeName: 'Pending store name',
            storeStatus: 'APPLICATION',
            category: 'ELECTRONICS',
            description: 'Private pending description',
            logoUrl: 'https://example.test/logo.png',
            bannerUrl: 'https://example.test/banner.png',
            views: 9,
            followers: 2,
            isOpen: false,
            opensAt: '09:00',
            workingHours: [
              {'day': 'MONDAY', 'opens': '09:00', 'closes': '18:00'},
            ],
          ),
        ),
        following: following,
        favorites: favorites,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Seller full name'), findsOneWidget);
    expect(find.text('Bireysel satıcı'), findsOneWidget);
    expect(find.text('Pending store name'), findsNothing);
    expect(find.text('Previous store title'), findsNothing);
    expect(find.text('Private pending description'), findsNothing);
    expect(find.text('Elektronik'), findsNothing);
    expect(find.text('Çalışma saatleri'), findsNothing);
    expect(find.text('Kapalı'), findsNothing);
  });

  testWidgets('missing store response shows the previous seller identity', (
    tester,
  ) async {
    final following = FollowingCubit(MockEngagementRepository.instance);
    final favorites = FavoritesCubit(MockEngagementRepository.instance);
    addTearDown(following.close);
    addTearDown(favorites.close);
    await tester.pumpWidget(
      _app(
        const StorePage(
          storeName: 'Store title from previous screen',
          sellerFullName: 'User full name',
          sellerId: 'seller-404',
          sellerType: SellerType.store,
        ),
        businessRepository: _TestBusinessRepository(),
        following: following,
        favorites: favorites,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('User full name'), findsOneWidget);
    expect(find.text('Store title from previous screen'), findsNothing);
    expect(find.text('Bireysel satıcı'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('own profile hides follow, message, and moderation menu', (
    tester,
  ) async {
    final authBloc = _AuthenticatedAuthBloc('seller-1');
    final following = FollowingCubit(MockEngagementRepository.instance);
    final favorites = FavoritesCubit(MockEngagementRepository.instance);
    addTearDown(following.close);
    addTearDown(favorites.close);
    await tester.pumpWidget(
      _app(
        const StorePage(
          storeName: 'My store',
          sellerFullName: 'Owner',
          sellerId: 'seller-1',
          sellerType: SellerType.store,
        ),
        businessRepository: _TestBusinessRepository(
          profile: const PublicStoreProfile(
            sellerId: 'seller-1',
            fullName: 'Owner',
            storeName: 'My store',
            storeStatus: 'ACTIVE',
          ),
          listings: const [
            Product(id: 'own-listing', title: 'Own listing', price: 250),
          ],
        ),
        following: following,
        favorites: favorites,
        authBloc: authBloc,
      ),
    );
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    expect(find.text(l10n.follow), findsNothing);
    expect(find.text(l10n.sellerMessage), findsNothing);
    expect(find.byType(ProductCard), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ProductCard),
        matching: find.byType(SvgPicture),
      ),
      findsNothing,
    );
    expect(find.byType(AppIconButton), findsNothing);
  });

  testWidgets('other seller menu offers block and report actions', (
    tester,
  ) async {
    final following = FollowingCubit(MockEngagementRepository.instance);
    final favorites = FavoritesCubit(MockEngagementRepository.instance);
    addTearDown(following.close);
    addTearDown(favorites.close);
    await tester.pumpWidget(
      _app(
        const StorePage(
          storeName: 'Store',
          sellerFullName: 'Seller',
          sellerId: 'seller-2',
          sellerType: SellerType.store,
        ),
        businessRepository: _TestBusinessRepository(
          profile: const PublicStoreProfile(
            sellerId: 'seller-2',
            fullName: 'Seller',
            storeName: 'Store',
            storeStatus: 'ACTIVE',
          ),
        ),
        following: following,
        favorites: favorites,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppIconButton));
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    expect(find.text(l10n.blockUser), findsOneWidget);
    expect(find.text(l10n.reportUser), findsOneWidget);
  });
}

Widget _app(
  Widget page, {
  required BusinessRepository businessRepository,
  required FollowingCubit following,
  required FavoritesCubit favorites,
  AuthBloc? authBloc,
  Locale locale = const Locale('tr'),
}) => ScreenUtilInit(
  designSize: const Size(375, 812),
  builder: (context, child) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<HomeRepository>.value(value: _TestHomeRepository()),
      RepositoryProvider<BusinessRepository>.value(value: businessRepository),
    ],
    child: BlocProvider<AuthBloc>(
      create: (_) => authBloc ?? AuthBloc(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<FollowingCubit>.value(value: following),
          BlocProvider<FavoritesCubit>.value(value: favorites),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: page,
        ),
      ),
    ),
  ),
);

class _TestHomeRepository implements HomeRepository {
  @override
  Future<PageResponse<FeedItem>> fetchListings({
    int page = 1,
    int size = 5,
    String? categoryId,
    String? subcategoryId,
    String? brand,
    String? cityId,
    String? sellerId,
    FeedTab tab = FeedTab.forYou,
    double? latitude,
    double? longitude,
    SellerType? sellerType,
    ListingFilter? filter,
    bool productsOnly = false,
  }) async => const PageResponse(
    items: [],
    page: 0,
    size: 50,
    totalElements: 0,
    totalPages: 0,
    last: true,
  );
}

class _TestBusinessRepository implements BusinessRepository {
  _TestBusinessRepository({this.profile, this.listings = const []});

  final PublicStoreProfile? profile;
  final List<Product> listings;

  @override
  StoreDraft? get currentDraft => null;

  @override
  Future<PublicStoreProfile?> fetchPublicStore(String sellerId) async =>
      profile;

  @override
  Future<PageResponse<Product>> fetchPublicStoreProductPage(
    String sellerId, {
    int page = 1,
    int size = 20,
  }) async => PageResponse(
    items: listings,
    page: page - 1,
    size: size,
    totalElements: listings.length,
    totalPages: listings.isEmpty ? 0 : 1,
    last: true,
  );

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<MyStore?> fetchMyStore() async => null;

  @override
  Future<StoreStatistics> fetchMyStoreStatistics({String range = '7d'}) =>
      throw UnimplementedError();
}

class _AuthenticatedAuthBloc extends AuthBloc {
  _AuthenticatedAuthBloc(String userId) : super() {
    emit(
      AuthState(
        status: AuthStatus.authenticated,
        session: AuthSession(
          accessToken: 'access',
          refreshToken: 'refresh',
          user: User(id: userId, fullName: 'Owner'),
        ),
      ),
    );
  }
}
