import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/store/my_store.dart';

class StoreStatusBanner extends StatelessWidget {
  const StoreStatusBanner({super.key, required this.store});

  final MyStore store;

  @override
  Widget build(BuildContext context) {
    final status = store.statusDisplay;
    final backendLabel = store.statusLabel?.trim();
    final label = backendLabel != null && backendLabel.isNotEmpty
        ? backendLabel
        : switch (status) {
            'APPLICATION' => context.l10n.storeStatusApplication,
            'ACTIVE' => context.l10n.storeApproved,
            'INACTIVE' => context.l10n.storeStatusInactive,
            'SUSPENDED' => context.l10n.storeStatusSuspended,
            'REJECTED' => context.l10n.storeStatusRejected,
            _ => status,
          };
    final rejectionReason = store.rejectionReason?.trim();
    final color = switch (status) {
      'APPLICATION' => AppColor.activeColor,
      'ACTIVE' => const Color(0xFF42C78A),
      'INACTIVE' => Colors.grey,
      'SUSPENDED' || 'REJECTED' => AppColor.error,
      _ => AppColor.activeColor,
    };

    return Container(
      key: ValueKey('store-status-$status'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: color, size: 18.sp),
          8.width,
          Expanded(
            child: Text(
              status == 'REJECTED' && rejectionReason?.isNotEmpty == true
                  ? '$label: $rejectionReason'
                  : label,
              style: TextStyle(
                color: color,
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
