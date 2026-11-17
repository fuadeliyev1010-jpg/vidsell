import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/pager/app_router.dart';
import 'package:vidsell/features/cabinet/pages/business_login_page.dart';
import 'package:vidsell/features/cabinet/pages/business_create_page.dart';
import 'package:vidsell/features/cabinet/repositories/profile_repository.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/features/discover/repositories/mock_business_repository.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/user/user.dart';

void main() {
  testWidgets(
    'API login displays the account phone without a verification flag',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const BusinessLoginPage()),
          routedPageRoute(),
        ],
      );
      addTearDown(router.dispose);

      final profileRepository = _TestProfileRepository(
        User.fromJson(const {
          'id': '00000000-0000-4000-8000-000000000001',
          'fullName': 'Test User',
          'countryCode': '+994',
          'phoneNumber': '505005050',
          'email': 'test@example.test',
          'avatarUrl': null,
          'gender': 'FEMALE',
          'role': 'BUYER',
          'createdAt': '2026-11-09T12:00:00Z',
        }),
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => RepositoryProvider<ProfileRepository>.value(
            value: profileRepository,
            child: RepositoryProvider<AppConfig>.value(
              value: const AppConfig(useMockBackend: false),
              child: MaterialApp.router(
                routerConfig: router,
                locale: const Locale('tr'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final phoneField = tester.widget<TextField>(find.byType(TextField));
      expect(phoneField.controller?.text, '+994505005050');
      expect(phoneField.readOnly, isTrue);
      final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
      expect(find.text(l10n.storePhoneNotVerified), findsNothing);
    },
  );

  testWidgets(
    'API store wizard exposes all original general-info fields and local image pickers',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) =>
                const BusinessCreatePage(phoneNumber: '+994501234567'),
          ),
          routedPageRoute(),
        ],
      );
      addTearDown(router.dispose);
      final repository = MockBusinessRepository.instance;
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => RepositoryProvider<BusinessRepository>.value(
            value: repository,
            child: RepositoryProvider<AppConfig>.value(
              value: const AppConfig(useMockBackend: false),
              child: MaterialApp.router(
                routerConfig: router,
                locale: const Locale('tr'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
      expect(find.text(l10n.stepOneOfThree), findsOneWidget);
      expect(find.text(l10n.storeFieldsSavedLocallyNote), findsOneWidget);
      expect(find.text(l10n.generalInfo), findsOneWidget);
      expect(find.text(l10n.storeLogo), findsOneWidget);
      expect(find.text(l10n.storeBanner), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(5));
      expect(find.byIcon(Icons.camera_alt_rounded), findsNWidgets(2));

      final logoPicker = find
          .ancestor(
            of: find.byIcon(Icons.camera_alt_rounded).first,
            matching: find.byType(GestureDetector),
          )
          .first;
      expect(tester.widget<GestureDetector>(logoPicker).onTap, isNotNull);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Store name');
      await tester.enterText(fields.at(1), 'Business title');
      await tester.enterText(fields.at(2), 'Legal title');
      await tester.enterText(fields.at(3), 'Store slogan');
      await tester.enterText(fields.at(4), 'Store description');

      await tester.tap(find.byIcon(Icons.chevron_right).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.categoryElectronics));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.categoryVehicles));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.storeCategoryReady));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(l10n.continueAction));
      await tester.tap(find.text(l10n.continueAction));
      await tester.pumpAndSettle();

      expect(find.text(l10n.stepTwoOfThree), findsOneWidget);
      await tester.ensureVisible(find.text(l10n.continueAction));
      await tester.tap(find.text(l10n.continueAction));
      await tester.pumpAndSettle();

      expect(find.text(l10n.stepOfThree('3')), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(5));
      await tester.tap(find.text(l10n.addContact));
      await tester.pumpAndSettle();
      expect(find.text(l10n.delete), findsOneWidget);
      expect(repository.currentDraft?.categoryNames, ['Elektronik', 'Araçlar']);
      expect(repository.currentDraft?.storeName, 'Store name');
      expect(repository.currentDraft?.storeTitle, 'Business title');
      expect(repository.currentDraft?.legalTitle, 'Legal title');
      expect(repository.currentDraft?.slogan, 'Store slogan');
      expect(repository.currentDraft?.description, 'Store description');

      final contactFields = find.byType(TextField);
      await tester.enterText(contactFields.at(2), 'invalid');
      await tester.enterText(contactFields.at(3), '');
      await tester.tap(find.text(l10n.send));
      await tester.pumpAndSettle();
      expect(find.text(l10n.invalidEmailAddress), findsOneWidget);
      expect(find.text(l10n.invalidContactPhone), findsOneWidget);
    },
  );

  testWidgets('mock store wizard keeps the same general-info design', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => RepositoryProvider<AppConfig>.value(
          value: const AppConfig(useMockBackend: true),
          child: const MaterialApp(
            locale: Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: BusinessCreatePage(phoneNumber: '+994501234567'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    expect(find.byType(TextField), findsNWidgets(5));
    expect(find.text(l10n.legalTitle), findsOneWidget);
    expect(find.text(l10n.storeFieldsSavedLocallyNote), findsOneWidget);
    expect(find.byIcon(Icons.camera_alt_rounded), findsNWidgets(2));
  });
}

class _TestProfileRepository implements ProfileRepository {
  const _TestProfileRepository(this.user);

  final User user;

  @override
  Future<User> fetchProfile() async => user;

  @override
  Future<User> updateProfile({
    required String name,
    required String about,
    String? avatarUrl,
    String? avatarPath,
    bool removeAvatar = false,
  }) async => user;
}
