import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';

import 'package:vidsell/l10n/app_localizations_extensions.dart';

class InactiveListingActionBottomSheet extends StatelessWidget {
  final VoidCallback onStatusChange;
  final VoidCallback onDelete;
  final VoidCallback? onReview;
  final VoidCallback? onEdit;
  final String? statusActionLabel;
  final IconData statusActionIcon;
  final bool showStatusAction;
  final bool showPromotionAction;
  final VoidCallback? onPromotion;
  final bool showMarkSoldAction;
  final VoidCallback? onMarkSold;

  const InactiveListingActionBottomSheet({
    super.key,
    required this.onStatusChange,
    required this.onDelete,
    this.onEdit,
    this.onReview,
    this.statusActionLabel,
    this.statusActionIcon = Icons.check_circle_outline,
    this.showStatusAction = true,
    this.showPromotionAction = false,
    this.onPromotion,
    this.showMarkSoldAction = false,
    this.onMarkSold,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: AppColor.primaryColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(
                  Icons.close_rounded,
                  color: Colors.grey.shade400,
                  size: 22.sp,
                ),
              ),
            ),
            8.height,
            if (onReview != null)
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onReview!();
                },
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(context.l10n.submitForReview),
              ),
            if (onEdit != null)
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onEdit!();
                },
                icon: const Icon(Icons.edit_outlined),
                label: Text(context.l10n.listingEdit),
              ),
            if (showStatusAction) ...[
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onStatusChange();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.activeColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(statusActionIcon, color: Colors.white, size: 20.sp),
                      SizedBox(width: 8.w),
                      Text(
                        statusActionLabel ?? context.l10n.activate,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              12.height,
            ],
            if (showPromotionAction && onPromotion != null) ...[
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onPromotion!();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColor.activeColor,
                    side: const BorderSide(color: AppColor.activeColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.rocket_launch_outlined, size: 20.sp),
                      SizedBox(width: 8.w),
                      Text(
                        context.l10n.listingBoostButton,
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              12.height,
            ],
            if (showMarkSoldAction && onMarkSold != null) ...[
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onMarkSold!();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    context.l10n.markListingSold,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              12.height,
            ],
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                onDelete();
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                    size: 20.sp,
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    context.l10n.delete,
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            4.height,
          ],
        ),
      ),
    );
  }
}
