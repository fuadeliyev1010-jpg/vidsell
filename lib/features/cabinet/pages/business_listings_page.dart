import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/config/feature_flags.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/core/services/listing_refresh_notifier.dart';
import 'package:vidsell/core/widgets/app_button.dart';
import 'package:vidsell/core/widgets/bottom_navigation.dart';
import 'package:vidsell/features/cabinet/widgets/cabin_appbar.dart';
import 'package:vidsell/features/cabinet/repositories/status_count_repository.dart';
import 'package:vidsell/features/cabinet/repositories/user_listing_repository.dart';
import 'package:vidsell/features/new_listing/pages/new_listing_page.dart';
import 'package:vidsell/models/enums/product_status.dart';
import 'package:vidsell/models/product/product.dart';

import 'package:vidsell/l10n/app_localizations_extensions.dart';

class BusinessListingsPage extends StatefulWidget {
  const BusinessListingsPage({super.key});

  @override
  State<BusinessListingsPage> createState() => _BusinessListingsPageState();
}

class _BusinessListingsPageState extends State<BusinessListingsPage> {
  static const _tabStatuses = [
    [ProductStatus.active],
    [ProductStatus.pendingPayment],
    [ProductStatus.inactive],
    [ProductStatus.rejected],
    [ProductStatus.underReview],
    [ProductStatus.sold],
  ];

  int _selectedTab = 0;
  late bool _paymentsEnabled;
  late final UserListingRepository _listingRepository;
  late final StatusCountRepository _statusCountRepository;
  Map<int, List<Product>> _listingsByTab = const {};
  Map<ProductStatus, int> _statusCounts = const {};
  final Set<int> _loadingTabs = {0, 1, 2, 3, 4, 5};
  Map<int, Object> _listingErrors = const {};
  Object? _statusCountsError;

  @override
  void initState() {
    super.initState();
    _paymentsEnabled = FeatureFlags.maybeOf(context)?.paymentsEnabled ?? false;
    _listingRepository = context.read<UserListingRepository>();
    _statusCountRepository = context.read<StatusCountRepository>();
    ListingRefreshNotifier.instance.addListener(_refreshListings);
    _loadListings();
    _loadStatusCounts();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final paymentsEnabled =
        FeatureFlags.maybeOf(context, listen: true)?.paymentsEnabled ?? false;
    if (paymentsEnabled == _paymentsEnabled) return;
    _paymentsEnabled = paymentsEnabled;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_loadListings());
    });
  }

  void _refreshListings() {
    _loadListings();
    _loadStatusCounts();
  }

  @override
  void dispose() {
    ListingRefreshNotifier.instance.removeListener(_refreshListings);
    super.dispose();
  }

  Future<void> _loadListings({int? onlyTab}) async {
    final tabIndexes = onlyTab == null ? _visibleTabIndices : [onlyTab];
    setState(() {
      _loadingTabs.addAll(tabIndexes);
      _listingsByTab = {..._listingsByTab}
        ..removeWhere((index, _) => tabIndexes.contains(index));
      _listingErrors = {..._listingErrors}
        ..removeWhere((index, _) => tabIndexes.contains(index));
    });
    await Future.wait(
      tabIndexes.map((index) async {
        try {
          final results = await Future.wait(
            _tabStatuses[index].map(
              (status) => _listingRepository.fetchMyListings(status: status),
            ),
          );
          if (!mounted) return;
          setState(() {
            _listingsByTab = {
              ..._listingsByTab,
              index: results.expand((products) => products).toList(),
            };
            _loadingTabs.remove(index);
          });
        } catch (error) {
          if (!mounted) return;
          setState(() {
            _listingErrors = {..._listingErrors, index: error};
            _loadingTabs.remove(index);
          });
        }
      }),
    );
  }

  List<int> get _visibleTabIndices => _paymentsEnabled
      ? List.generate(_tabStatuses.length, (index) => index)
      : const [0, 2, 3, 4, 5];

  Future<void> _loadStatusCounts() async {
    setState(() {
      _statusCounts = const {};
      _statusCountsError = null;
    });
    try {
      final counts = await _statusCountRepository.fetchStatusCounts();
      if (!mounted) return;
      setState(() {
        _statusCounts = {for (final item in counts) item.status: item.count};
        _statusCountsError = null;
      });
    } catch (error) {
      if (mounted) setState(() => _statusCountsError = error);
    }
  }

  int _statusCount(int index) {
    if (_statusCounts.isEmpty) return _listingsByTab[index]?.length ?? 0;
    return _tabStatuses[index].fold(
      0,
      (total, status) => total + (_statusCounts[status] ?? 0),
    );
  }

  String _tabLabel(int index) => switch (index) {
    0 => context.l10n.active,
    1 => context.l10n.listingStatusPendingPayment,
    2 => context.l10n.listingStatusInactive,
    3 => context.l10n.listingStatusRejected,
    4 => context.l10n.listingStatusUnderReview,
    _ => context.l10n.listingStatusSold,
  };

  @override
  Widget build(BuildContext context) {
    FeatureFlags.maybeOf(context, listen: true);
    return Scaffold(
      appBar: CabinAppbar(title: context.l10n.myListings),
      backgroundColor: AppColor.primaryColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            16.height,
            if (_statusCountsError != null)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                child: Text(
                  context.l10n.genericError,
                  style: TextStyle(
                    color: Colors.orange.shade300,
                    fontSize: 11.sp,
                  ),
                ),
              ),
            _buildTabs(),
            Expanded(child: _buildListingsTab(_selectedTab)),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavigation(currentNavIndex: 4),
    );
  }

  Widget _buildTabs() {
    return SizedBox(
      height: 36.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _visibleTabIndices.length,
        separatorBuilder: (context, index) => 12.width,
        itemBuilder: (context, index) {
          final tabIndex = _visibleTabIndices[index];
          final isSelected = tabIndex == _selectedTab;

          return InkWell(
            onTap: () => setState(() => _selectedTab = tabIndex),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isSelected
                        ? AppColor.activeColor
                        : AppColor.bgSecondary,
                    width: isSelected ? 1.5.h : 1.h,
                  ),
                ),
              ),
              child: Text(
                '${_tabLabel(tabIndex)} (${_statusCount(tabIndex)})',
                maxLines: 1,
                style: AppTextStyle.primaryText.copyWith(
                  color: isSelected
                      ? AppColor.activeColor
                      : AppColor.tertiaryTextColor,
                  fontSize: 14.sp,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildListingsTab(int index) {
    if (_loadingTabs.contains(index)) {
      return const Center(
        child: CircularProgressIndicator(color: AppColor.activeColor),
      );
    }
    final error = _listingErrors[index];
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.homeLoadError,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 13.sp),
            ),
            TextButton(
              onPressed: () => _loadListings(onlyTab: index),
              child: Text(context.l10n.retryAgain),
            ),
          ],
        ),
      );
    }
    final listings = _listingsByTab[index] ?? const <Product>[];
    if (listings.isEmpty) {
      return Center(child: _buildEmptyState(index));
    }
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 20.h),
      itemCount: listings.length,
      separatorBuilder: (_, _) => 8.height,
      itemBuilder: (context, itemIndex) {
        final product = listings[itemIndex];
        return Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: AppColor.bgSurfaceColor,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.title,
                style: AppTextStyle.primaryText.copyWith(
                  color: Colors.white,
                  fontSize: 14.sp,
                ),
              ),
              4.height,
              Text(
                '${product.price} ${product.currency}',
                style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
              ),
              if (product.status == ProductStatus.underReview) ...[
                6.height,
                Text(
                  product.statusLabel?.trim().isNotEmpty == true
                      ? product.statusLabel!
                      : context.l10n.moderationStatus,
                  style: AppTextStyle.mutedText.copyWith(
                    color: AppColor.activeColor,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(int index) {
    final tabTitle = switch (index) {
      0 => context.l10n.emptyActiveListings,
      1 => context.l10n.emptyPendingPaymentListings,
      2 => context.l10n.emptyInactiveListings,
      3 => context.l10n.emptyRejectedListings,
      4 => context.l10n.emptyReviewListings,
      _ => context.l10n.emptySoldListings,
    };

    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: 4.w),
      padding: EdgeInsets.fromLTRB(14.w, 16.h, 14.w, 16.h),
      decoration: BoxDecoration(
        color: AppColor.bgSurfaceColor,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tabTitle,
            style: AppTextStyle.primaryText.copyWith(
              color: Colors.white,
              fontSize: 14.sp,
            ),
          ),
          14.height,
          Text(
            context.l10n.businessListingsPrompt,
            style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
          ),
          14.height,
          SizedBox(
            width: double.infinity,
            child: AppButton(
              text: context.l10n.postListingAction,
              icon: Icons.add,
              height: 45.h,
              color: AppColor.bgElevated,
              onPressed: () => context.goTo(const NewListingPage()),
            ),
          ),
        ],
      ),
    );
  }
}
