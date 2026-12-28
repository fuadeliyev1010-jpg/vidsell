import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vidsell/core/pager/app_router.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/features/new_listing/pages/edit_listing_page.dart';
import 'package:vidsell/features/new_listing/repositories/listing_repository.dart';
import 'package:vidsell/features/new_listing/repositories/mock_listing_repository.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/product/product.dart';

void main() {
  testWidgets('editor validates price and saves changes to the same product', (
    tester,
  ) async {
    const original = Product(
      id: 'listing',
      title: 'Camera',
      price: 100,
      city: 'Ankara',
      description: 'Used camera',
    );
    Product? saved;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  context.goTo(const EditListingPage(product: original)),
              child: const Text('Open'),
            ),
          ),
        ),
        routedPageRoute(),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      RepositoryProvider<ListingRepository>.value(
        value: MockListingRepository(onListingCreated: (p) => saved = p),
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Add photo'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'New camera');
    await tester.enterText(fields.at(1), '0');
    final save = find.byType(FilledButton);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.text('Price must be greater than 0.'), findsOneWidget);
    await tester.ensureVisible(fields.at(1));
    await tester.pumpAndSettle();
    await tester.enterText(fields.at(1), '55,25');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved?.id, 'listing');
    expect(saved?.title, 'New camera');
    expect(saved?.price, 55.25);
    expect(find.text('Open'), findsOneWidget);
  });
}
