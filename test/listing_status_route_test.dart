import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:vidsell/core/config/feature_flags.dart';
import 'package:vidsell/core/pager/app_router.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/features/new_listing/pages/listing_promotion_page.dart';
import 'package:vidsell/features/new_listing/repositories/mock_promotion_repository.dart';
import 'package:vidsell/features/new_listing/repositories/promotion_repository.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/enums/product_status.dart';
import 'package:vidsell/models/product/product.dart';

void main() {
  testWidgets('creation ID and server status survive promotion navigation', (
    tester,
  ) async {
    final flags = FeatureFlags.forTesting(promotionsEnabled: true);
    addTearDown(flags.dispose);
    tester.view.physicalSize = const Size(375, 812);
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
                  id: 'product-42',
                  title: 'Phone',
                  price: 1250,
                  city: 'Baku',
                  status: ProductStatus.underReview,
                ),
              ),
              child: const Text('Open promotion'),
            ),
          ),
        ),
        listingPromotionRoute(),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => ChangeNotifierProvider<FeatureFlags>.value(
          value: flags,
          child: RepositoryProvider<PromotionRepository>.value(
            value: MockPromotionRepository(),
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
    await tester.tap(find.text('Open promotion'));
    await tester.pumpAndSettle();

    final page = tester.widget<ListingPromotionPage>(
      find.byType(ListingPromotionPage),
    );
    expect(page.product.id, 'product-42');
    expect(page.product.status, ProductStatus.underReview);
  });

  testWidgets('disabled promotions skip the promotion step', (tester) async {
    final flags = FeatureFlags.forTesting();
    addTearDown(flags.dispose);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.goToListingPromotion(
                product: const Product(
                  id: 'product-43',
                  title: 'Phone',
                  price: 1250,
                  city: 'Baku',
                  status: ProductStatus.underReview,
                ),
              ),
              child: const Text('Open promotion'),
            ),
          ),
        ),
        listingPromotionRoute(),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => ChangeNotifierProvider<FeatureFlags>.value(
          value: flags,
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open promotion'));
    await tester.pumpAndSettle();

    expect(find.byType(ListingPromotionPage), findsNothing);
    expect(find.text('Elan moderasiyaya göndərildi'), findsWidgets);
    expect(find.text('MODERASİYADA'), findsOneWidget);
    expect(find.text('Xidmət'), findsNothing);
    expect(find.text('Ödəniləcək'), findsNothing);
    expect(find.textContaining('ödəmə iade'), findsNothing);
  });
}
