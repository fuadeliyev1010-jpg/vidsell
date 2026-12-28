import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vidsell/core/pager/app_router.dart';
import 'package:vidsell/features/cabinet/pages/edit_profile_page.dart';
import 'package:vidsell/features/cabinet/repositories/mock_profile_repository.dart';
import 'package:vidsell/features/home/page/store_page.dart';
import 'package:vidsell/features/new_listing/models/listing_draft.dart';
import 'package:vidsell/features/discover/repositories/marketplace_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/cabinet/pages/blocked_users_page.dart';
import 'package:vidsell/features/cabinet/repositories/api_profile_repository.dart';
import 'package:vidsell/features/discover/pages/nearby_page.dart';
import 'package:vidsell/features/discover/repositories/api_catalog_repository.dart';
import 'package:vidsell/features/discover/repositories/city_repository.dart';
import 'package:vidsell/features/discover/repositories/engagement_repository.dart';
import 'package:vidsell/features/discover/repositories/mock_engagement_repository.dart';
import 'package:vidsell/features/new_listing/repositories/api_promotion_repository.dart';
import 'package:vidsell/features/new_listing/widgets/listing_options.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/enums/product_condition.dart';

class _Client extends Fake implements ApiClient {
  final responses = <String, dynamic>{};
  final queries = <String, Map<String, dynamic>?>{};
  Object? body;
  String? posted;
  @override
  String? get mediaOrigin => null;
  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    queries[path] = queryParameters;
    if (!responses.containsKey(path)) throw StateError(path);
    return responses[path];
  }

  @override
  Future<dynamic> post(String path, {Object? data}) async {
    posted = path;
    return responses[path];
  }

  @override
  Future<dynamic> put(String path, {Object? data}) async {
    body = data;
    return responses[path];
  }
}

Widget app(Widget home) => MaterialApp(
  home: home,
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
);

void main() {
  late _Client client;
  late MarketplaceApi api;
  const center = LatLng(41, 29);
  setUp(() {
    client = _Client();
    api = MarketplaceApi(client);
  });
  test('category options respect server group, label and uniqueness', () async {
    client.responses['/products/subcategory-options'] = [
      {'categoryCode': 'TRANSPORT', 'code': 'CARS', 'label': 'Cars'},
      {'categoryCode': 'TRANSPORT', 'code': 'CARS', 'label': 'Other'},
      {'categoryCode': 'ELECTRONICS', 'code': 'PHONES', 'label': 'Phones'},
    ];
    final items = await ApiSubcategoryRepository(
      client,
    ).fetchForCategory('vehicles');
    expect(items.single.label, 'Cars');
    expect(client.queries.values.single, {'category': 'TRANSPORT'});
  });
  test(
    'popular terms come first and unknown conditions are filtered',
    () async {
      client.responses.addAll({
        '/products/brands': [' Acme ', 'Bell'],
        '/products/popular/brands': [
          {'name': 'ACME'},
        ],
        '/products/popular/models': [
          {'name': 'M1'},
        ],
        '/products/conditions': ['USED', 'FOR_PARTS', 'INVALID'],
      });
      final result = await api.options();
      expect(result.brands, ['ACME', 'Bell']);
      expect(result.models, ['M1']);
      expect(result.conditions, [
        ProductCondition.used,
        ProductCondition.forParts,
      ]);
    },
  );
  test('missing catalog keeps all four conditions available', () async {
    expect((await api.options()).conditions, hasLength(4));
  });
  test(
    'city catalog preserves all provinces and prioritizes known server cities',
    () async {
      client.responses['/products/cities'] = ['Ankara', 'Ankara', 'unknown'];
      final cities = await ApiCityRepository(client).fetchCities();
      expect(cities.first.name, 'Ankara');
      expect(cities, hasLength(81));
    },
  );
  test('pins reject invalid coordinates and duplicate products', () async {
    client.responses['/products/map'] = {
      'pins': [
        {
          'id': 'p',
          'latitude': 41,
          'longitude': 29,
          'title': 'Phone',
          'price': 25,
        },
        {
          'id': 'p',
          'latitude': 41,
          'longitude': 29,
          'title': 'Phone',
          'price': 25,
        },
        {'id': 'q', 'latitude': 91, 'longitude': 29},
      ],
    };
    expect((await api.pins(center, 25)).single.id, 'p');
    expect(client.queries.values.single, {
      'lat': 41,
      'lng': 29,
      'radiusKm': 25,
      'limit': 200,
    });
    await expectLater(api.pins(center, 250), throwsArgumentError);
  });
  test('nearby uses Spring page numbering and retains distance', () async {
    client.responses['/products/nearby'] = {
      'content': [
        {'id': 'x', 'distanceKm': 3.2},
      ],
      'last': false,
      'totalPages': 2,
    };
    final page = await api.nearby(center, 5, 0);
    expect(page.items.single.distanceKm, 3.2);
    expect(page.last, isFalse);
    expect(client.queries.values.single?['page'], 0);
  });
  test('share validates product and URL before offering a link', () async {
    const path = '/products/p/share';
    client.responses[path] = {
      'productId': 'p',
      'shareUrl': 'https://example.test/p',
    };
    expect(await api.share('p'), 'https://example.test/p');
    client.responses[path] = {
      'productId': 'q',
      'shareUrl': 'https://example.test/q',
    };
    await expectLater(api.share('p'), throwsFormatException);
    client.responses[path] = {'productId': 'p', 'shareUrl': 'file:///tmp/p'};
    await expectLater(api.share('p'), throwsFormatException);
  });
  test('listing moderation is a separate owner action', () async {
    await api.submitForReview('p');
    expect(client.posted, '/products/p/submit-review');
  });
  test('rate requires a valid percentage and incoming messages', () async {
    const path = '/storefronts/s/response-rate';
    client.responses[path] = {'messagesReceived': 0, 'responseRate': 0};
    expect(await api.responseRate('s'), isNull);
    client.responses[path] = {'messagesReceived': 10, 'responseRate': 80};
    expect(await api.responseRate('s'), 80);
  });
  test('availability keeps zero quota and skips malformed counts', () async {
    client.responses['/promotions/availability'] = {
      'plans': [
        {'type': 'VIP', 'freeRemaining': 0},
        {'type': 'BOOST', 'freeRemaining': -1},
      ],
    };
    expect(await ApiPromotionRepository(client).remainingQuota(), {'VIP': 0});
  });
  test('email update sends only the trimmed email', () async {
    client.responses['/users/me'] = {'id': 'u', 'email': 'a@example.test'};
    final user = await ApiProfileRepository(
      client,
    ).updateEmail(' a@example.test ');
    expect(client.body, {'email': 'a@example.test'});
    expect(user.email, 'a@example.test');
  });
  testWidgets('denied location makes no API requests', (tester) async {
    await tester.pumpWidget(
      RepositoryProvider<MarketplaceApi>.value(
        value: api,
        child: app(NearbyPage(locate: () async => null)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(client.queries, isEmpty);
  });
  testWidgets('suggestions filter and populate a field', (tester) async {
    final controller = TextEditingController(text: 'be');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(Scaffold(body: TermSuggestions(controller, const ['Acme', 'Bell']))),
    );
    expect(find.text('Acme'), findsNothing);
    await tester.tap(find.text('Bell'));
    expect(controller.text, 'Bell');
  });
  testWidgets('unblocking requires confirmation and updates the list', (
    tester,
  ) async {
    final repo = MockEngagementRepository(sessionStore: InMemorySessionStore());
    await repo.blockUser('Jane');
    await tester.pumpWidget(
      RepositoryProvider<EngagementRepository>.value(
        value: repo,
        child: app(const BlockedUsersPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Unblock user'));
    await tester.pumpAndSettle();
    expect(await repo.fetchBlockedUsers(), hasLength(1));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(await repo.fetchBlockedUsers(), isEmpty);
    expect(find.text('Jane'), findsNothing);
  });

  test('all draft conditions round-trip to a distinct API code', () {
    expect(
      ListingCondition.values.map((e) => e.productCondition.code).toSet(),
      {'NEW', 'USED', 'LIKE_NEW', 'FOR_PARTS'},
    );
  });
  testWidgets(
    'profile preview opens the signed-in seller page without a delete prompt',
    (tester) async {
      final repo = MockProfileRepository();
      final user = await repo.fetchProfile();
      StorePage? preview;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => EditProfilePage(profileRepository: repo),
          ),
          GoRoute(
            path: '/page/:name',
            builder: (_, state) {
              preview = (state.extra as RoutedPage).child as StorePage;
              return const Scaffold(body: Text('preview'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.text('See how other users view your profile');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(preview?.sellerId, user.id);
      expect(find.byType(AlertDialog), findsNothing);
    },
  );
}
