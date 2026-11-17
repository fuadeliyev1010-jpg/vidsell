import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/features/new_listing/widgets/listing_form_components.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';

class ListingPriceSection extends StatelessWidget {
  const ListingPriceSection({
    super.key,
    required this.priceController,
    this.errorText,
    this.onChanged,
  });

  final TextEditingController priceController;
  final String? errorText;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: listingFieldDecoration,
          child: TextField(
            controller: priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [ListingPriceInputFormatter()],
            onChanged: (_) => onChanged?.call(),
            style: AppTextStyle.primaryText.copyWith(
              color: Colors.white,
              fontSize: 14.sp,
            ),
            decoration:
                listingInputDecoration(
                  label: context.l10n.listingPriceLabel,
                ).copyWith(
                  suffixText: '₺',
                  suffixStyle: AppTextStyle.primaryText.copyWith(
                    color: AppColor.tertiaryTextColor,
                    fontSize: 14.sp,
                  ),
                ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: EdgeInsets.only(left: 12.w, top: 5.h),
            child: Text(
              errorText!,
              style: TextStyle(color: Colors.redAccent, fontSize: 12.sp),
            ),
          ),
      ],
    );
  }
}

double? parseListingPrice(String value) =>
    double.tryParse(value.trim().replaceAll(',', '.'));

class ListingPriceInputFormatter extends TextInputFormatter {
  const ListingPriceInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!RegExp(r'^[0-9]*[.,]?[0-9]*$').hasMatch(newValue.text)) {
      return oldValue;
    }
    return newValue;
  }
}
