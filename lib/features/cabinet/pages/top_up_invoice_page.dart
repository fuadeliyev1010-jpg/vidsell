import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/core/widgets/top_up_payment_summary_card.dart';
import 'package:vidsell/features/cabinet/repositories/wallet_repository.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/enums/payment_method.dart';
import 'package:vidsell/models/enums/top_up_status.dart';
import 'package:vidsell/models/wallet/top_up_intent.dart';
import 'package:vidsell/models/wallet/top_up_request.dart';

class TopUpInvoicePage extends StatefulWidget {
  const TopUpInvoicePage({
    super.key,
    required this.amount,
    required this.currency,
  });

  final double amount;
  final String currency;

  @override
  State<TopUpInvoicePage> createState() => _TopUpInvoicePageState();
}

class _TopUpInvoicePageState extends State<TopUpInvoicePage> {
  late Future<TopUpIntent> _intentFuture;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    _intentFuture = _createInvoice();
  }

  Future<TopUpIntent> _createInvoice() {
    if (!TopUpRequest.isValidAmount(widget.amount)) {
      return Future.error(ArgumentError('Invalid top-up amount.'));
    }
    return context.read<WalletRepository>().createTopUpIntent(
      request: TopUpRequest(
        amount: widget.amount,
        paymentMethod: PaymentMethod.bankTransfer,
      ),
    );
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
          context.l10n.bankTransferTitle,
          style: AppTextStyle.primaryText.copyWith(
            color: Colors.white,
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: FutureBuilder<TopUpIntent>(
          future: _intentFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColor.activeColor),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(24.r),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.l10n.localizedApiError(snapshot.error!),
                        textAlign: TextAlign.center,
                        style: AppTextStyle.primaryText.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      12.height,
                      TextButton(
                        onPressed: () =>
                            setState(() => _intentFuture = _createInvoice()),
                        child: Text(context.l10n.retry),
                      ),
                    ],
                  ),
                ),
              );
            }

            final intent = snapshot.data!;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
              child: Column(
                children: [
                  TopUpPaymentSummaryCard(
                    amount: widget.amount,
                    currency: widget.currency,
                  ),
                  16.height,
                  Container(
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
                          context.l10n.topUpInvoiceNumber(intent.invoiceNumber),
                          style: AppTextStyle.primaryText.copyWith(
                            color: Colors.white,
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        12.height,
                        Text(
                          _statusLabel(intent),
                          style: AppTextStyle.mutedText.copyWith(
                            fontSize: 13.sp,
                          ),
                        ),
                        16.height,
                        SizedBox(
                          height: 48.h,
                          child: ElevatedButton(
                            onPressed: _isChecking
                                ? null
                                : () => _checkStatus(intent),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.activeColor,
                            ),
                            child: _isChecking
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(context.l10n.checkPaymentStatus),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  String _statusLabel(TopUpIntent intent) {
    if (intent.statusLabel?.isNotEmpty == true) return intent.statusLabel!;
    return switch (TopUpStatus.fromCode(intent.status)) {
      TopUpStatus.pending => context.l10n.topUpStatusPending,
      TopUpStatus.completed => context.l10n.topUpStatusCompleted,
      TopUpStatus.failed => context.l10n.topUpStatusFailed,
      TopUpStatus.expired => context.l10n.topUpStatusExpired,
      TopUpStatus.unknown => context.l10n.topUpStatusPending,
      _ => context.l10n.topUpStatusPending,
    };
  }

  Future<void> _checkStatus(TopUpIntent intent) async {
    setState(() => _isChecking = true);
    try {
      final updated = await context.read<WalletRepository>().fetchTopUpIntent(
        intent.id,
      );
      if (!mounted) return;
      setState(() => _intentFuture = Future.value(updated));
      switch (TopUpStatus.fromCode(updated.status)) {
        case TopUpStatus.completed:
          context.goBack(true);
        case TopUpStatus.failed:
        case TopUpStatus.expired:
          _showMessage(context.l10n.topUpPaymentUnavailable);
        case TopUpStatus.pending:
        case TopUpStatus.unknown:
          break;
        default:
          break;
      }
    } catch (error) {
      _showMessage(context.l10n.localizedApiError(error));
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
