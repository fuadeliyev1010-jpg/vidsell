import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/features/cabinet/pages/top_up_payment_page.dart';
import 'package:vidsell/features/cabinet/repositories/wallet_repository.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/enums/payment_method.dart';
import 'package:vidsell/models/wallet/top_up_intent.dart';
import 'package:vidsell/models/wallet/top_up_request.dart';

void main() {
  test('card number input is digit-only, grouped, and capped at 16 digits', () {
    const formatter = CardNumberInputFormatter();

    final formatted = formatter.formatEditUpdate(
      const TextEditingValue(),
      const TextEditingValue(
        text: '1234567890123456',
        selection: TextSelection.collapsed(offset: 16),
      ),
    );
    final tooLong = formatter.formatEditUpdate(
      formatted,
      const TextEditingValue(
        text: '1234 5678 9012 34567',
        selection: TextSelection.collapsed(offset: 20),
      ),
    );

    expect(formatted.text, '1234 5678 9012 3456');
    expect(tooLong.text, formatted.text);
  });

  testWidgets(
    'empty card form shows Turkish inline errors without submitting',
    (tester) async {
      final repository = _WalletRepositorySpy();
      await tester.pumpWidget(
        RepositoryProvider<WalletRepository>.value(
          value: repository,
          child: const ScreenUtilInit(
            designSize: Size(375, 812),
            child: MaterialApp(
              locale: Locale('tr'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: TopUpPaymentPage(amount: 25, currency: 'TRY'),
            ),
          ),
        ),
      );

      final submitButton = find.byKey(const ValueKey('topUpConfirmButton'));
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('Ad Soyad alanı zorunludur.'), findsOneWidget);
      expect(find.text('Kart numarası 16 haneli olmalıdır.'), findsOneWidget);
      expect(find.text('Ay 01-12 arasında olmalıdır.'), findsOneWidget);
      expect(find.text('Yıl 2 haneli olmalıdır.'), findsOneWidget);
      expect(find.text('CVV 3 veya 4 haneli olmalıdır.'), findsOneWidget);
      expect(find.text('Onayla'), findsOneWidget);
      expect(repository.createIntentCalls, 0);
    },
  );

  testWidgets('valid card details are cleared and never enter top-up request', (
    tester,
  ) async {
    final repository = _WalletRepositorySpy();
    await tester.pumpWidget(_paymentPage(repository));

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Test User');
    await tester.enterText(fields.at(1), '4242424242424242');
    await tester.enterText(fields.at(2), '12');
    await tester.enterText(fields.at(3), '29');
    await tester.enterText(fields.at(4), '123');
    await tester.pump();

    final submitButton = find.byKey(const ValueKey('topUpConfirmButton'));
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(repository.lastRequest?.amount, 25);
    expect(repository.lastRequest?.paymentMethod, PaymentMethod.card);
    expect(repository.confirmCalls, 1);
    expect(
      fields.evaluate().map(
        (element) => (element.widget as TextField).controller!.text,
      ),
      everyElement(isEmpty),
    );
  });
}

class _WalletRepositorySpy implements WalletRepository {
  int createIntentCalls = 0;
  int confirmCalls = 0;
  TopUpRequest? lastRequest;

  @override
  Future<TopUpIntent> createTopUpIntent({required TopUpRequest request}) async {
    createIntentCalls++;
    lastRequest = request;
    return TopUpIntent(
      id: 'intent-1',
      amount: request.amount,
      method: request.paymentMethod.code,
      status: 'PENDING',
      invoiceNumber: 'INV-1',
    );
  }

  @override
  Future<TopUpIntent> confirmTopUp(String id) async {
    confirmCalls++;
    throw StateError('Payments are unavailable.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _paymentPage(WalletRepository repository) =>
    RepositoryProvider<WalletRepository>.value(
      value: repository,
      child: const ScreenUtilInit(
        designSize: Size(375, 812),
        child: MaterialApp(
          locale: Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TopUpPaymentPage(amount: 25, currency: 'TRY'),
        ),
      ),
    );
