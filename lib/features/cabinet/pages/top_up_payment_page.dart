import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/utils/currency_formatter.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/core/widgets/top_up_payment_summary_card.dart';
import 'package:vidsell/features/cabinet/pages/top_up_invoice_page.dart';
import 'package:vidsell/features/cabinet/repositories/wallet_repository.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/enums/payment_method.dart';
import 'package:vidsell/models/enums/top_up_status.dart';
import 'package:vidsell/models/wallet/top_up_request.dart';

class TopUpPaymentPage extends StatefulWidget {
  const TopUpPaymentPage({
    super.key,
    required this.amount,
    required this.currency,
  });

  final double amount;
  final String currency;

  @override
  State<TopUpPaymentPage> createState() => _TopUpPaymentPageState();
}

class _TopUpPaymentPageState extends State<TopUpPaymentPage> {
  final _nameController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _monthController = TextEditingController();
  final _yearController = TextEditingController();
  final _cvvController = TextEditingController();
  final Map<String, String> _fieldErrors = {};
  bool _isSubmitting = false;

  @override
  void dispose() {
    _clearSensitiveFields();
    _nameController.dispose();
    _cardNumberController.dispose();
    _monthController.dispose();
    _yearController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white,
            size: 18.sp,
          ),
          onPressed: context.goBack,
        ),
        title: Text(
          context.l10n.topUpBalance,
          style: AppTextStyle.primaryText.copyWith(
            color: Colors.white,
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
          child: Column(
            children: [
              TopUpPaymentSummaryCard(
                amount: widget.amount,
                currency: widget.currency,
              ),
              16.height,
              _buildCardForm(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardForm() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: AppColor.bgSecondary,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.topUpTestNotice,
            style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
          ),
          16.height,
          _buildField(
            key: 'name',
            controller: _nameController,
            label: context.l10n.cardholderNameLabel,
          ),
          12.height,
          _buildField(
            key: 'cardNumber',
            controller: _cardNumberController,
            label: context.l10n.cardNumberLabel,
            keyboardType: TextInputType.number,
            inputFormatters: const [CardNumberInputFormatter()],
          ),
          12.height,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildField(
                  key: 'month',
                  controller: _monthController,
                  label: context.l10n.cardExpiryMonthLabel,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                ),
              ),
              12.width,
              Expanded(
                child: _buildField(
                  key: 'year',
                  controller: _yearController,
                  label: context.l10n.cardExpiryYearLabel,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                ),
              ),
            ],
          ),
          12.height,
          _buildField(
            key: 'cvv',
            controller: _cvvController,
            label: context.l10n.cardCvvLabel,
            keyboardType: TextInputType.number,
            obscureText: true,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
          ),
          18.height,
          SizedBox(
            height: 50.h,
            child: ElevatedButton(
              key: const ValueKey('topUpConfirmButton'),
              onPressed: _isSubmitting ? null : _submitPayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.activeColor,
                disabledBackgroundColor: AppColor.activeColor,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_isSubmitting) ...[
                    SizedBox(
                      width: 18.r,
                      height: 18.r,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    8.width,
                  ],
                  Text(
                    context.l10n.topUpConfirm,
                    style: AppTextStyle.primaryText.copyWith(
                      color: Colors.white,
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          8.height,
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: _isSubmitting ? null : _openBankTransferInvoice,
              child: Text(
                context.l10n.bankTransferPay,
                style: AppTextStyle.mutedText.copyWith(
                  color: AppColor.activeColor,
                  fontSize: 12.sp,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColor.activeColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required String key,
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    List<TextInputFormatter> inputFormatters = const [],
  }) {
    final error = _fieldErrors[key];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          inputFormatters: inputFormatters,
          autocorrect: false,
          enableSuggestions: false,
          style: TextStyle(color: Colors.white, fontSize: 14.sp),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: TextStyle(
              color: error == null ? Colors.grey.shade400 : Colors.redAccent,
              fontSize: 13.sp,
            ),
            filled: true,
            fillColor: AppColor.bgElevated,
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14.w,
              vertical: 13.h,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: AppColor.activeColor, width: 1.w),
            ),
          ),
          onChanged: (_) {
            if (_fieldErrors.containsKey(key)) {
              setState(() => _fieldErrors.remove(key));
            }
          },
        ),
        if (error != null)
          Padding(
            padding: EdgeInsets.only(left: 8.w, top: 5.h),
            child: Text(
              error,
              style: TextStyle(color: Colors.redAccent, fontSize: 11.sp),
            ),
          ),
      ],
    );
  }

  bool _validateCardFields() {
    final l10n = context.l10n;
    final cardDigits = _cardNumberController.text.replaceAll(RegExp(r'\D'), '');
    final month = int.tryParse(_monthController.text);
    final errors = <String, String>{
      if (_nameController.text.trim().isEmpty) 'name': l10n.topUpNameRequired,
      if (cardDigits.length != 16) 'cardNumber': l10n.topUpCardNumberInvalid,
      if (month == null || month < 1 || month > 12)
        'month': l10n.topUpExpiryMonthInvalid,
      if (!RegExp(r'^\d{2}$').hasMatch(_yearController.text))
        'year': l10n.topUpExpiryYearInvalid,
      if (!RegExp(r'^\d{3,4}$').hasMatch(_cvvController.text))
        'cvv': l10n.topUpCvvInvalid,
    };
    setState(() {
      _fieldErrors
        ..clear()
        ..addAll(errors);
    });
    return errors.isEmpty;
  }

  Future<void> _submitPayment() async {
    FocusScope.of(context).unfocus();
    if (!_validateCardFields()) return;
    if (!TopUpRequest.isValidAmount(widget.amount)) {
      _showMessage(
        context.l10n.amountRangeError(
          CurrencyFormatter.formatCurrency(widget.currency),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    _clearSensitiveFields();
    try {
      final repository = context.read<WalletRepository>();
      final intent = await repository.createTopUpIntent(
        request: TopUpRequest(
          amount: widget.amount,
          paymentMethod: PaymentMethod.card,
        ),
      );
      final confirmed = await repository.confirmTopUp(intent.id);
      if (!mounted) return;
      if (TopUpStatus.fromCode(confirmed.status) != TopUpStatus.completed) {
        _showMessage(context.l10n.topUpPaymentUnavailable);
        return;
      }
      context.goBack(true);
    } catch (error) {
      _showMessage(context.l10n.localizedApiError(error));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _openBankTransferInvoice() async {
    _clearSensitiveFields();
    final completed = await context.goTo<bool>(
      TopUpInvoicePage(amount: widget.amount, currency: widget.currency),
    );
    if (completed == true && mounted) context.goBack(true);
  }

  void _clearSensitiveFields() {
    _nameController.clear();
    _cardNumberController.clear();
    _monthController.clear();
    _yearController.clear();
    _cvvController.clear();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class CardNumberInputFormatter extends TextInputFormatter {
  const CardNumberInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 16) return oldValue;
    final formatted = [
      for (var index = 0; index < digits.length; index += 4)
        digits.substring(
          index,
          index + 4 > digits.length ? digits.length : index + 4,
        ),
    ].join(' ');
    final digitsBeforeCursor = newValue.text
        .substring(
          0,
          newValue.selection.extentOffset.clamp(0, newValue.text.length),
        )
        .replaceAll(RegExp(r'\D'), '')
        .length
        .clamp(0, digits.length);
    var cursorOffset = digitsBeforeCursor;
    if (digitsBeforeCursor > 0) {
      cursorOffset += (digitsBeforeCursor - 1) ~/ 4;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }
}
