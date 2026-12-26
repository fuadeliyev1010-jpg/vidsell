// Vidsell widget smoke test.
//
// Verifies that the root app widget builds and renders the login page
// without throwing any errors.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/main.dart';

void main() {
  testWidgets('App smoke test — renders without crashing', (
    WidgetTester tester,
  ) async {
    // Wrap in ScreenUtilInit so .sp / .w / .h extensions work in tests.
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        minTextAdapt: true,
        builder: (_, child) => const MyApp(),
      ),
    );

    // App providers mount on the first frame; startup flag loading is detached.
    expect(find.byType(BlocProvider<AuthBloc>), findsOneWidget);
    expect(find.byType(Scaffold), findsWidgets);
  });
}
