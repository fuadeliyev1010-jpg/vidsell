import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/store/store_phone_number.dart';

Future<StorePhoneNumber?> showStorePhonePicker(
  BuildContext context,
  List<StorePhoneNumber> phoneNumbers,
) {
  return showModalBottomSheet<StorePhoneNumber>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) => Container(
      padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 24.h),
      decoration: BoxDecoration(
        color: AppColor.bgSurfaceColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.phone,
              style: AppTextStyle.primaryText.copyWith(
                color: Colors.white,
                fontSize: 17.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            12.height,
            for (final phone in phoneNumbers)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.call_outlined,
                  color: AppColor.activeColor,
                  size: 20.sp,
                ),
                title: Text(
                  '${phone.countryCode} ${phone.phoneNumber}',
                  style: AppTextStyle.primaryText.copyWith(
                    color: Colors.white,
                    fontSize: 14.sp,
                  ),
                ),
                onTap: () => Navigator.pop(context, phone),
              ),
          ],
        ),
      ),
    ),
  );
}
