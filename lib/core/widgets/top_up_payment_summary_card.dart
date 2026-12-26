import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/config/merchant_info.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/utils/currency_formatter.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';

class TopUpPaymentSummaryCard extends StatelessWidget {
  const TopUpPaymentSummaryCard({
    super.key,
    required this.amount,
    required this.currency,
  });

  final double amount;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: AppColor.bgSecondary,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        children: [
          _SummaryRow(
            label: context.l10n.topUpPaymentAmount,
            value: CurrencyFormatter.formatPrice(
              amount,
              currency,
              decimalDigits: 2,
            ),
            emphasized: true,
          ),
          10.height,
          _SummaryRow(
            label: context.l10n.sellerLabel,
            value: MerchantInfo.sellerName,
          ),
          8.height,
          _SummaryRow(
            label: context.l10n.merchantTaxIdLabel,
            value: MerchantInfo.taxId,
          ),
          8.height,
          _SummaryRow(
            label: context.l10n.merchantContactNumberLabel,
            value: MerchantInfo.contactNumber,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: emphasized ? Colors.white : Colors.grey.shade400,
      fontSize: emphasized ? 13.sp : 12.sp,
      fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
    );
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        SizedBox(width: 8.w),
        Text(
          value,
          textAlign: TextAlign.right,
          style: style.copyWith(
            color: emphasized ? AppColor.activeColor : Colors.white,
          ),
        ),
      ],
    );
  }
}
