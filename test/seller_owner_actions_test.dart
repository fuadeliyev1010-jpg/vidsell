import 'package:vidsell/features/discover/models/listing_filter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/auth/models/auth_session.dart';
import 'package:vidsell/features/discover/bloc/following_cubit.dart';
import 'package:vidsell/features/discover/models/store_draft.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/features/discover/repositories/engagement_repository.dart';
import 'package:vidsell/features/discover/repositories/mock_engagement_repository.dart';
import 'package:vidsell/features/home/page/store_page.dart';
import 'package:vidsell/features/home/repositories/home_repository.dart';
import 'package:vidsell/features/home/widgets/product_details_sheet.dart';
import 'package:vidsell/features/messages/repositories/messaging_repository.dart';
import 'package:vidsell/features/messages/utils/open_seller_chat.dart';
import 'package:vidsell/features/messages/model/conversation_model.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/common/page_response.dart';
import 'package:vidsell/models/enums/feed_tab.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/store/my_store.dart';
import 'package:vidsell/models/store/public_store_profile.dart';
import 'package:vidsell/models/store/store_statistics.dart';
import 'package:vidsell/models/user/user.dart';
import 'package:vidsell/models/video/feed_item.dart';

void main() {
  testWidgets('own product hides message, quick replies, report, and block', (
    tester,
  ) async {
    _setTestSize(tester);
    final authBloc = _AuthenticatedAuthBloc('seller-1');
    addTearDown(authBloc.close);
    await tester.pumpWidget(
      _testApp(
        authBloc: authBloc,
        child: const ProductDetailsSheet(
          listing: Product(
            id: 'listing-1',
            title: 'My listing',
            price: 250,
            sellerId: 'seller-1',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    expect(find.text(l10n.sellerMessage), findsNothing);
    expect(find.text(l10n.sellerGreetingCurrent), findsNothing);
    expect(find.text(l10n.report), findsNothing);
    expect(find.text(l10n.block), findsNothing);
    expect(find.text(l10n.askAboutProduct), findsNothing);
  });

  testWidgets('own store profile hides follow, message, and block actions', (
    tester,
  ) async {
    _setTestSize(tester);
    final authBloc = _AuthenticatedAuthBloc('seller-1');
    final following = FollowingCubit(MockEngagementRepository.instance);
    addTearDown(authBloc.close);
    addTearDown(following.close);
    await tester.pumpWidget(
      _testApp(
        authBloc: authBloc,
        child: BlocProvider<FollowingCubit>.value(
          value: following,
          child: const StorePage(
            storeName: 'My store',
            sellerId: 'seller-1',
            sellerType: SellerType.store,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    expect(find.text(l10n.follow), findsNothing);
    expect(find.text(l10n.sellerMessage), findsNothing);
    expect(find.byIcon(Icons.block), findsNothing);
  });

  testWidgets('opening own listing does not create a conversation', (
    tester,
  ) async {
    _setTestSize(tester);
    final authBloc = _AuthenticatedAuthBloc('seller-1');
    final messagingRepository = _CountingMessagingRepository();
    addTearDown(authBloc.close);
    await tester.pumpWidget(
      _testApp(
        authBloc: authBloc,
        child: RepositoryProvider<MessagingRepository>.value(
          value: messagingRepository,
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => openSellerChat(
                context,
                const Product(
                  id: 'listing-1',
                  title: 'My listing',
                  price: 250,
                  sellerId: 'seller-1',
                ),
              ),
              child: const Text('Open chat'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open chat'));
    await tester.pump();

    expect(messagingRepository.createCalls, 0);
    expect(find.text('Kendinize mesaj gönderemezsiniz.'), findsOneWidget);
  });
}

void _setTestSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(375, 812);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _testApp({required AuthBloc authBloc, required Widget child}) =>
    ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, _) => MultiRepositoryProvider(
        providers: [
          RepositoryProvider<HomeRepository>.value(
            value: _EmptyHomeRepository(),
          ),
          RepositoryProvider<BusinessRepository>.value(
            value: _BusinessRepository(),
          ),
          RepositoryProvider<EngagementRepository>.value(
            value: MockEngagementRepository.instance,
          ),
        ],
        child: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: MaterialApp(
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: child),
          ),
        ),
      ),
    );

class _AuthenticatedAuthBloc extends AuthBloc {
  _AuthenticatedAuthBloc(String userId) : super() {
    emit(
      AuthState(
        status: AuthStatus.authenticated,
        session: AuthSession(
          accessToken: 'access',
          refreshToken: 'refresh',
          user: User(id: userId),
        ),
      ),
    );
  }
}

class _EmptyHomeRepository implements HomeRepository {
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

class _BusinessRepository implements BusinessRepository {
  @override
  StoreDraft? get currentDraft => null;

  @override
  Future<PublicStoreProfile?> fetchPublicStore(String sellerId) async =>
      const PublicStoreProfile(
        sellerId: 'seller-1',
        storeName: 'My store',
        storeStatus: 'ACTIVE',
      );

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
  Future<MyStore?> fetchMyStore() async => null;

  @override
  Future<StoreStatistics> fetchMyStoreStatistics({String range = '7d'}) =>
      throw UnimplementedError();

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CountingMessagingRepository implements MessagingRepository {
  int createCalls = 0;

  @override
  Future<ConversationModel> createConversation({
    required String recipientId,
    required String? productId,
    required String content,
    required String participantName,
    String? participantAvatar,
    String? listingTitle,
    String? listingImage,
    String? listingPrice,
  }) async {
    createCalls++;
    throw StateError('Unexpected conversation request.');
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
