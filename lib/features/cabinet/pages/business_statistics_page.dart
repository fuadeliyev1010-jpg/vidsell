import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/core/widgets/bottom_navigation.dart';
import 'package:vidsell/features/cabinet/widgets/cabin_appbar.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/features/discover/utils/store_availability.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/store/store_statistics.dart';

class BusinessStatisticsPage extends StatefulWidget {
  const BusinessStatisticsPage({super.key});

  @override
  State<BusinessStatisticsPage> createState() => _BusinessStatisticsPageState();
}

class _BusinessStatisticsPageState extends State<BusinessStatisticsPage> {
  String _range = '7d';
  late Future<StoreStatistics> _statisticsFuture;

  @override
  void initState() {
    super.initState();
    _statisticsFuture = _fetchStatistics(_range);
  }

  Future<StoreStatistics> _fetchStatistics(String range) =>
      context.read<BusinessRepository>().fetchMyStoreStatistics(range: range);

  void _selectRange(String range) {
    if (_range == range) return;
    setState(() {
      _range = range;
      _statisticsFuture = _fetchStatistics(range);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      appBar: CabinAppbar(title: context.l10n.statistics),
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<StoreStatistics>(
          future: _statisticsFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final message = isStoreUnavailableUntilApproved(snapshot.error)
                  ? context.l10n.storeAvailableAfterApproval
                  : context.l10n.genericError;
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(24.w),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: AppTextStyle.mutedText.copyWith(fontSize: 14.sp),
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppColor.activeColor),
              );
            }
            return _buildStatistics(context, snapshot.data!);
          },
        ),
      ),
      bottomNavigationBar: const BottomNavigation(currentNavIndex: 4),
    );
  }

  Widget _buildStatistics(BuildContext context, StoreStatistics statistics) {
    return ListView(
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 24.h),
      children: [
        _buildRangeSelector(context),
        14.height,
        Row(
          children: [
            Expanded(
              child: _StatisticsTotalCard(
                value: statistics.views,
                label: context.l10n.storeStatsViews,
              ),
            ),
            8.width,
            Expanded(
              child: _StatisticsTotalCard(
                value: statistics.calls,
                label: context.l10n.storeStatsCalls,
              ),
            ),
            8.width,
            Expanded(
              child: _StatisticsTotalCard(
                value: statistics.messages,
                label: context.l10n.messages,
              ),
            ),
          ],
        ),
        14.height,
        _StatisticsChartCard(
          title: context.l10n.storeStatsViews,
          points: statistics.series,
          valueForPoint: (point) => point.views,
        ),
        10.height,
        _StatisticsChartCard(
          title: context.l10n.storeStatsCalls,
          points: statistics.series,
          valueForPoint: (point) => point.calls,
        ),
        10.height,
        _StatisticsChartCard(
          title: context.l10n.messages,
          points: statistics.series,
          valueForPoint: (point) => point.messages,
        ),
      ],
    );
  }

  Widget _buildRangeSelector(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: BoxDecoration(
        color: AppColor.bgSecondary,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: _RangeButton(
              label: context.l10n.lastSevenDays,
              selected: _range == '7d',
              onPressed: () => _selectRange('7d'),
            ),
          ),
          Expanded(
            child: _RangeButton(
              label: context.l10n.lastThirtyDays,
              selected: _range == '30d',
              onPressed: () => _selectRange('30d'),
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeButton extends StatelessWidget {
  const _RangeButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: selected ? Colors.white : AppColor.secondaryTextColor,
      backgroundColor: selected ? AppColor.activeColor : Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9.r)),
      padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 8.w),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyle.primaryText.copyWith(
        color: selected ? Colors.white : AppColor.secondaryTextColor,
        fontSize: 12.sp,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _StatisticsTotalCard extends StatelessWidget {
  const _StatisticsTotalCard({required this.value, required this.label});

  final int? value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: 82.h),
    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 12.h),
    decoration: BoxDecoration(
      color: AppColor.bgSecondary,
      borderRadius: BorderRadius.circular(12.r),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${value ?? 0}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyle.primaryText.copyWith(
            color: Colors.white,
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        5.height,
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyle.mutedText.copyWith(fontSize: 11.sp),
        ),
      ],
    ),
  );
}

class _StatisticsChartCard extends StatelessWidget {
  const _StatisticsChartCard({
    required this.title,
    required this.points,
    required this.valueForPoint,
  });

  final String title;
  final List<DailyPoint> points;
  final int? Function(DailyPoint) valueForPoint;

  @override
  Widget build(BuildContext context) {
    final values = points.map(valueForPoint).toList(growable: false);
    final hasDailyValues = values.any((value) => value != null);

    return Container(
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 10.h),
      decoration: BoxDecoration(
        color: AppColor.bgSecondary,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyle.primaryText.copyWith(
              color: Colors.white,
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          8.height,
          if (!hasDailyValues)
            SizedBox(
              height: 110.h,
              child: Center(
                child: Text(
                  context.l10n.businessStatsEmpty,
                  textAlign: TextAlign.center,
                  style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 122.h,
              width: double.infinity,
              child: CustomPaint(
                painter: _StatisticsBarChartPainter(
                  values: values.map((value) => value ?? 0).toList(),
                  labelStyle: AppTextStyle.mutedText.copyWith(fontSize: 9.sp),
                ),
              ),
            ),
            4.height,
            _buildDateLabels(context),
          ],
        ],
      ),
    );
  }

  Widget _buildDateLabels(BuildContext context) {
    if (points.length > 7) {
      final indices = <int>{0, 5, 10, 15, 20, 25, points.length - 1}
          .where((index) => index < points.length)
          .toList()
        ..sort();
      return Row(
        children: [
          for (final index in indices)
            Expanded(
              child: Text(
                '${points[index].date?.day ?? ''}',
                textAlign: TextAlign.center,
                style: AppTextStyle.mutedText.copyWith(fontSize: 9.sp),
              ),
            ),
        ],
      );
    }

    return Row(
      children: [
        for (final point in points)
          Expanded(
            child: Text(
              _weekdayLabel(context, point.date?.weekday),
              textAlign: TextAlign.center,
              style: AppTextStyle.mutedText.copyWith(fontSize: 9.sp),
            ),
          ),
      ],
    );
  }

  String _weekdayLabel(BuildContext context, int? weekday) => switch (weekday) {
    DateTime.monday => context.l10n.weekdayMondayShort,
    DateTime.tuesday => context.l10n.weekdayTuesdayShort,
    DateTime.wednesday => context.l10n.weekdayWednesdayShort,
    DateTime.thursday => context.l10n.weekdayThursdayShort,
    DateTime.friday => context.l10n.weekdayFridayShort,
    DateTime.saturday => context.l10n.weekdaySaturdayShort,
    DateTime.sunday => context.l10n.weekdaySundayShort,
    _ => '',
  };
}

class _StatisticsBarChartPainter extends CustomPainter {
  const _StatisticsBarChartPainter({
    required this.values,
    required this.labelStyle,
  });

  final List<int> values;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const leftInset = 31.0;
    const rightInset = 4.0;
    const topInset = 8.0;
    const bottomInset = 8.0;
    final plotWidth = size.width - leftInset - rightInset;
    final plotHeight = size.height - topInset - bottomInset;
    if (plotWidth <= 0 || plotHeight <= 0) return;

    final maxValue = math
        .max(1, values.reduce((left, right) => left > right ? left : right))
        .toDouble();
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var line = 0; line <= 3; line++) {
      final y = topInset + plotHeight * line / 3;
      for (var x = leftInset; x < leftInset + plotWidth; x += 7) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 4, leftInset + plotWidth).toDouble(), y),
          gridPaint,
        );
      }
      final tick = (maxValue * (3 - line) / 3).round();
      final painter = TextPainter(
        text: TextSpan(text: '$tick', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(0, y - painter.height / 2));
    }

    final barPaint = Paint()
      ..color = AppColor.activeColor
      ..style = PaintingStyle.fill;
    final slotWidth = plotWidth / values.length;
    final barWidth = math.min(14.0, slotWidth * 0.58).toDouble();
    for (var index = 0; index < values.length; index++) {
      final barHeight = plotHeight * values[index] / maxValue;
      final left = leftInset + slotWidth * index + (slotWidth - barWidth) / 2;
      final top = topInset + plotHeight - barHeight;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, barWidth, barHeight),
          const Radius.circular(3),
        ),
        barPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StatisticsBarChartPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.labelStyle != labelStyle;
}
