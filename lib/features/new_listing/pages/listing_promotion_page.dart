import 'package:vidsell/features/new_listing/repositories/api_promotion_repository.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/utils/currency_formatter.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/features/home/widgets/subscription_shared_widgets.dart';
import 'package:vidsell/features/new_listing/pages/listing_promotion_plan_page.dart';
import 'package:vidsell/features/new_listing/pages/listing_submission_success_page.dart';
import 'package:vidsell/features/new_listing/repositories/promotion_repository.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/enums/promotion_type.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/promotion/promotion_package.dart';

class ListingPromotionPage extends StatefulWidget {
  const ListingPromotionPage({super.key, required this.product});

  final Product product;

  @override
  State<ListingPromotionPage> createState() => _ListingPromotionPageState();
}

class _ListingPromotionPageState extends State<ListingPromotionPage> {
  late final PromotionRepository _promotionRepository;
  late Future<PromotionCatalog> _catalogFuture;
  PromotionType? _selectedService;
  bool _openingPlan = false;
  Future<Map<String, int>>? quota;
  void _loadQuota() {
    final repository = _promotionRepository;
    if (repository is ApiPromotionRepository) {
      quota = repository.remainingQuota().catchError(
        (Object _) => <String, int>{},
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _promotionRepository = context.read<PromotionRepository>();
    _catalogFuture = _promotionRepository.fetchPackages();
    _loadQuota();
  }

  void _reloadPackages() {
    _loadQuota();
    setState(() => _catalogFuture = _promotionRepository.fetchPackages());
  }

  Future<void> _continuePromotion(PromotionCatalog catalog) async {
    if (_openingPlan) return;
    final service =
        _services(
          catalog.packages,
        ).where((item) => item == _selectedService).firstOrNull ??
        _services(catalog.packages).firstOrNull;
    if (service == null) return;

    final packages = catalog.packages
        .where((item) => item.service == service)
        .toList(growable: false);
    setState(() => _openingPlan = true);
    await context.goTo(
      ListingPromotionPlanPage(
        product: widget.product,
        packages: packages,
        freeQuotaConfigured: catalog.freeQuotaConfigured,
      ),
    );
    if (mounted) setState(() => _openingPlan = false);
  }

  List<PromotionType> _services(List<PromotionPackage> packages) {
    const order = [
      PromotionType.vip,
      PromotionType.premium,
      PromotionType.boost,
    ];
    return order
        .where((service) => packages.any((item) => item.service == service))
        .toList(growable: false);
  }

  void _finishListing() {
    context.goAndClear(
      ListingSubmissionSuccessPage(
        product: widget.product,
        package: null,
        purchase: null,
        paidAmount: 0,
        currency: widget.product.currency,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PromotionCatalog>(
      future: _catalogFuture,
      builder: (context, snapshot) {
        final services = snapshot.hasData
            ? _services(snapshot.data!.packages)
            : const <PromotionType>[];
        final selected =
            services
                .where((service) => service == _selectedService)
                .firstOrNull ??
            services.firstOrNull;
        return Scaffold(
          backgroundColor: AppColor.primaryColor,
          body: SafeArea(
            child: Column(
              children: [
                SubscriptionHeader(
                  title: context.l10n.newListing,
                  onBackTap: context.goBack,
                ),
                10.height,
                Divider(height: 1.h, color: AppColor.bgSecondary),
                14.height,
                Expanded(child: _buildContent(snapshot, services, selected)),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: _buildFooter(snapshot.data),
          ),
        );
      },
    );
  }

  Widget _buildContent(
    AsyncSnapshot<PromotionCatalog> snapshot,
    List<PromotionType> services,
    PromotionType? selected,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return const Center(
        child: CircularProgressIndicator(color: AppColor.activeColor),
      );
    }
    if (snapshot.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.localizedApiError(snapshot.error!),
              style: AppTextStyle.mutedText,
            ),
            8.height,
            TextButton(
              onPressed: _reloadPackages,
              child: Text(context.l10n.retry),
            ),
          ],
        ),
      );
    }
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildListingPreview(),
          if (quota != null && selected != null)
            FutureBuilder<Map<String, int>>(
              future: quota,
              builder: (context, snapshot) {
                final count = snapshot.data?[selected.code];
                if (count == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    '${context.l10n.promotionRemaining} · ${selected.code} · $count',
                    style: AppTextStyle.mutedText,
                  ),
                );
              },
            ),
          if (services.isEmpty) ...[
            20.height,
            Center(
              child: Text(
                context.l10n.promotionServicesUnavailable,
                textAlign: TextAlign.center,
                style: AppTextStyle.mutedText,
              ),
            ),
          ] else ...[
            16.height,
            for (var index = 0; index < services.length; index++) ...[
              if (index > 0) 12.height,
              _buildServiceOption(
                services[index],
                name: snapshot.data!.packages
                    .firstWhere((item) => item.service == services[index])
                    .name,
                selected: services[index] == selected,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildListingPreview() {
    return Container(
      height: 88.h,
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColor.bgSurfaceColor,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: [
          _ListingPhoto(path: widget.product.imageUrls.firstOrNull ?? ''),
          12.width,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.product.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.primaryText.copyWith(
                    color: Colors.white,
                    fontSize: 14.sp,
                  ),
                ),
                2.height,
                Text(
                  CurrencyFormatter.formatPrice(
                    widget.product.price,
                    widget.product.currency,
                    decimalDigits: 2,
                  ),
                  style: AppTextStyle.primaryText.copyWith(
                    color: AppColor.activeColor,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (widget.product.city case final city? when city.isNotEmpty)
                  Text(
                    city,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceOption(
    PromotionType service, {
    required String name,
    required bool selected,
  }) {
    final description = switch (service) {
      PromotionType.vip => context.l10n.listingPromotionVipDescription,
      PromotionType.premium => context.l10n.listingPromotionPremiumDescription,
      PromotionType.boost => context.l10n.listingPromotionBoostDescription,
      _ => '',
    };
    final icon = switch (service) {
      PromotionType.vip => Icons.king_bed_rounded,
      PromotionType.premium => Icons.star_rounded,
      PromotionType.boost => Icons.trending_up_rounded,
      _ => Icons.campaign_outlined,
    };
    final color = switch (service) {
      PromotionType.vip => const Color(0xFFB779FF),
      PromotionType.premium => const Color(0xFFFFB21A),
      PromotionType.boost => const Color(0xFF26D07C),
      _ => AppColor.activeColor,
    };
    return InkWell(
      borderRadius: BorderRadius.circular(12.r),
      onTap: () => setState(() => _selectedService = service),
      child: Container(
        height: 73.h,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF111C26) : Colors.transparent,
          border: Border.all(
            color: selected ? AppColor.activeColor : const Color(0xFF242A34),
          ),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: const Color(0xFF252D3A),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Icon(icon, color: color, size: 22.sp),
            ),
            10.width,
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.trim().isNotEmpty ? name : _serviceName(service),
                    style: AppTextStyle.primaryText.copyWith(
                      color: selected ? AppColor.activeColor : Colors.white,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  3.height,
                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
                  ),
                ],
              ),
            ),
            8.width,
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppColor.activeColor : const Color(0xFF4B5563),
              size: 16.sp,
            ),
          ],
        ),
      ),
    );
  }

  String _serviceName(PromotionType service) => switch (service) {
    PromotionType.vip => 'VIP',
    PromotionType.premium => 'PREMIUM',
    PromotionType.boost => 'BOOST',
    _ => '',
  };

  Widget _buildFooter(PromotionCatalog? catalog) {
    final canContinue =
        catalog != null &&
        _services(catalog.packages).isNotEmpty &&
        !_openingPlan;
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 16.h),
      color: const Color(0xFF191D24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 45.h,
            child: ElevatedButton(
              onPressed: canContinue ? () => _continuePromotion(catalog) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.activeColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColor.bgElevated,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              child: _openingPlan
                  ? SizedBox(
                      width: 18.w,
                      height: 18.w,
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(context.l10n.promotionContinue),
            ),
          ),
          8.height,
          SizedBox(
            width: double.infinity,
            height: 45.h,
            child: TextButton(
              onPressed: _finishListing,
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFF252C37),
                foregroundColor: const Color(0xFFB0B5BE),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              child: Text(context.l10n.postOnly),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingPhoto extends StatelessWidget {
  const _ListingPhoto({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(7.r),
      child: SizedBox(
        width: 56.w,
        height: 56.h,
        child: path.startsWith('http://') || path.startsWith('https://')
            ? Image.network(
                path,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _placeholder(),
              )
            : path.isNotEmpty
            ? Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
  }

  Widget _placeholder() => Container(
    color: AppColor.surfaceHighlight,
    child: Icon(Icons.image_outlined, color: AppColor.mutedColor, size: 20.sp),
  );
}
