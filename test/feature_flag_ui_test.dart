import 'package:vidsell/features/discover/models/listing_filter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vidsell/core/config/feature_flags.dart';
import 'package:vidsell/features/discover/pages/category_results_page.dart';
import 'package:vidsell/features/discover/repositories/mock_subcategory_repository.dart';
import 'package:vidsell/features/discover/repositories/subcategory_repository.dart';
import 'package:vidsell/features/home/repositories/home_repository.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/common/page_response.dart';
import 'package:vidsell/models/enums/feed_tab.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:vidsell/models/video/feed_item.dart';

void main() {
  testWidgets('FeatureFlags provider rebuilds widgets after flag changes', (
    tester,
  ) async {
    final flags = FeatureFlags.forTesting();
    addTearDown(flags.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<FeatureFlags>.value(
        value: flags,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Text(
              FeatureFlags.walletEnabledFor(context)
                  ? 'Wallet visible'
                  : 'Wallet hidden',
            ),
          ),
        ),
      ),
    );
    expect(find.text('Wallet hidden'), findsOneWidget);

    flags.setForTesting(walletEnabled: true);
    await tester.pump();

    expect(find.text('Wallet visible'), findsOneWidget);
  });

  testWidgets('VIP section follows the promotions feature flag', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final enabled in [false, true]) {
      final flags = FeatureFlags.forTesting(promotionsEnabled: enabled);
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => ChangeNotifierProvider<FeatureFlags>.value(
            value: flags,
            child: MultiRepositoryProvider(
              providers: [
                RepositoryProvider<HomeRepository>.value(
                  value: _EmptyHomeRepository(),
                ),
                RepositoryProvider<SubcategoryRepository>.value(
                  value: MockSubcategoryRepository(),
                ),
              ],
              child: const MaterialApp(
                locale: Locale('tr'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: CategoryResultsPage(title: 'Telefonlar'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('VIP ilanlar'), enabled ? findsOneWidget : findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      flags.dispose();
    }
  });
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
  }) async => PageResponse(
    items: const [],
    page: page - 1,
    size: size,
    totalElements: 0,
    totalPages: 0,
    last: true,
  );
}
