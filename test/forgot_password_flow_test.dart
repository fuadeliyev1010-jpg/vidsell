import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/pager/app_router.dart';
import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/auth/repositories/api_auth_repository.dart';
import 'package:vidsell/features/auth/repositories/auth_repository.dart';
import 'package:vidsell/features/auth/repositories/mock_auth_repository.dart';
import 'package:vidsell/features/login/page/forgot_password_page.dart';
import 'package:vidsell/features/login/page/login_page.dart';
import 'package:vidsell/l10n/app_localizations.dart';

void main() {
  for (final apiMode in [true, false]) {
    testWidgets(
      '${apiMode ? 'API' : 'mock'} recovery route shares AuthRepository and completes reset',
      (tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fixture = _RecoveryApiAdapter();
        final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'))
          ..httpClientAdapter = fixture;
        final sessionStore = InMemorySessionStore();
        final apiClient = ApiClient(
          config: const AppConfig(
            apiBaseUrl: 'https://api.example.test/api/v1',
            useMockBackend: false,
          ),
          sessionStore: sessionStore,
          dio: dio,
        );
        final AuthRepository repository = apiMode
            ? ApiAuthRepository(client: apiClient, sessionStore: sessionStore)
            : MockAuthRepository(sessionStore: sessionStore);
        final authBloc = AuthBloc(repository: repository)
          ..add(const AuthStarted());
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (context, state) => const LoginPage()),
            routedPageRoute(),
          ],
        );
        addTearDown(() async {
          router.dispose();
          await authBloc.close();
          apiClient.dispose();
          dio.close(force: true);
        });

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(375, 812),
            minTextAdapt: true,
            builder: (context, child) =>
                RepositoryProvider<AuthRepository>.value(
                  value: repository,
                  child: RepositoryProvider<AppConfig>.value(
                    value: AppConfig(
                      apiBaseUrl: 'https://api.example.test/api/v1',
                      useMockBackend: !apiMode,
                    ),
                    child: BlocProvider<AuthBloc>.value(
                      value: authBloc,
                      child: MaterialApp.router(
                        routerConfig: router,
                        theme: apiMode ? ThemeData.dark() : ThemeData.light(),
                        locale: const Locale('en'),
                        supportedLocales: AppLocalizations.supportedLocales,
                        localizationsDelegates:
                            AppLocalizations.localizationsDelegates,
                      ),
                    ),
                  ),
                ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('I forgot my password'));
        await tester.pumpAndSettle();
        expect(find.byType(ForgotPasswordPage), findsOneWidget);
        expect(tester.takeException(), isNull);

        final phoneField = find.byType(TextField).first;
        await tester.enterText(phoneField, '+994501234567890');
        await tester.pumpAndSettle();
        final fieldRect = tester.getRect(find.byType(InputDecorator).first);
        final phoneLabelRect = tester.getRect(find.text('Phone'));
        expect(phoneLabelRect.top, greaterThan(fieldRect.top));
        expect(
          tester.widget<TextField>(phoneField).decoration!.contentPadding,
          const EdgeInsets.fromLTRB(16, 20, 16, 10),
        );
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text('Send SMS code'));
        await tester.tap(find.text('Send SMS code'));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNWidgets(4));
        expect(tester.takeException(), isNull);

        await tester.enterText(find.byType(TextField).at(1), '123456');
        await tester.enterText(find.byType(TextField).at(2), 'new-password');
        await tester.enterText(find.byType(TextField).at(3), 'new-password');
        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(
          find.text('Password updated. You can now sign in.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        if (apiMode) {
          expect(fixture.requests.map((request) => request.path), [
            '/auth/forgot-password',
            '/auth/verify-otp',
            '/auth/reset-password',
          ]);
          expect(fixture.requests[0].data, {
            'countryCode': '+994',
            'phoneNumber': '501234567890',
          });
          expect(fixture.requests[1].data, {
            'countryCode': '+994',
            'phoneNumber': '501234567890',
            'code': '123456',
          });
          expect(fixture.requests[2].data, {
            'resetToken': 'reset-token-fixture',
            'newPassword': 'new-password',
          });
        } else {
          expect(fixture.requests, isEmpty);
        }

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}

class _RecoveryApiAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = switch (options.path) {
      '/auth/forgot-password' => {'message': 'sent'},
      '/auth/verify-otp' => {'resetToken': 'reset-token-fixture'},
      '/auth/reset-password' => {'message': 'updated'},
      _ => throw StateError('Unexpected recovery request: ${options.path}'),
    };
    return ResponseBody.fromString(
      jsonEncode(response),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
