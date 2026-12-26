import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/utils/currency_formatter.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/features/cabinet/pages/wallet_page.dart';
import 'package:vidsell/features/cabinet/repositories/wallet_repository.dart';
import 'package:vidsell/features/home/widgets/subscription_shared_widgets.dart';
import 'package:vidsell/features/new_listing/pages/listing_submission_success_page.dart';
import 'package:vidsell/features/new_listing/repositories/promotion_repository.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/enums/promotion_type.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/promotion/promotion_package.dart';
import 'package:vidsell/models/promotion/promotion_purchase.dart';
import 'package:vidsell/models/wallet/wallet_balance.dart';

class ListingPromotionPlanPage extends StatefulWidget {
  const ListingPromotionPlanPage({
    super.key,
    required this.product,
    required this.packages,
    required this.freeQuotaConfigured,
  });

  final Product product;
  final List<PromotionPackage> packages;
  final bool freeQuotaConfigured;

  @override
  State<ListingPromotionPlanPage> createState() =>
      _ListingPromotionPlanPageState();
}

class _ListingPromotionPlanPageState extends State<ListingPromotionPlanPage> {
  late final PromotionRepository _promotionRepository;
  late final WalletRepository _walletRepository;
  late Future<WalletBalance> _walletFuture;
  late PromotionPackage _selectedPackage;
  String? _requestKey;
  bool _isSubmitting = false;
  bool _serverReportedInsufficientBalance = false;

  @override
  void initState() {
    super.initState();
    _promotionRepository = context.read<PromotionRepository>();
    _walletRepository = context.read<WalletRepository>();
    _walletFuture = _walletRepository.fetchWallet();
    _selectedPackage = widget.packages.first;
  }

  void _reloadWallet() {
    setState(() {
      _walletFuture = _walletRepository.fetchWallet();
      _serverReportedInsufficientBalance = false;
    });
  }

  Future<void> _openWallet() async {
    await context.goTo(const WalletPage());
    if (!mounted) return;
    _reloadWallet();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WalletBalance>(
      future: _walletFuture,
      builder: (context, walletSnapshot) => Scaffold(
        backgroundColor: AppColor.primaryColor,
        body: SafeArea(
          child: Column(
            children: [
              SubscriptionHeader(
                title: _selectedPackage.name.trim().isNotEmpty
                    ? _selectedPackage.name
                    : _serviceName(_selectedPackage.service),
                icon: _icon,
                iconColor: _iconColor,
                onBackTap: context.goBack,
              ),
              10.height,
              Divider(height: 1.h, color: AppColor.bgSecondary),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 16.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _description,
                        style: AppTextStyle.mutedText.copyWith(
                          color: const Color(0xFFB0B5BE),
                          fontSize: 14.sp,
                          height: 1.45,
                        ),
                      ),
                      20.height,
                      for (final package in widget.packages) ...[
                        if (package != widget.packages.first) 10.height,
                        _buildPackageOption(package),
                      ],
                      16.height,
                      if (widget.freeQuotaConfigured &&
                          _selectedPackage.price == 0)
                        _buildFreeBadge()
                      else
                        _buildBalanceNotice(walletSnapshot),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: _buildFooter(walletSnapshot),
        ),
      ),
    );
  }

  IconData get _icon => switch (_selectedPackage.service) {
    PromotionType.vip => Icons.king_bed_rounded,
    PromotionType.premium => Icons.star_rounded,
    PromotionType.boost => Icons.trending_up_rounded,
    _ => Icons.campaign_outlined,
  };

  Color get _iconColor => switch (_selectedPackage.service) {
    PromotionType.vip => const Color(0xFFB779FF),
    PromotionType.premium => const Color(0xFFFFB21A),
    PromotionType.boost => const Color(0xFF26D07C),
    _ => AppColor.activeColor,
  };

  String get _description => switch (_selectedPackage.service) {
    PromotionType.vip => context.l10n.vipSubscriptionDescription,
    PromotionType.premium => context.l10n.premiumSubscriptionDescription,
    PromotionType.boost => context.l10n.boostSubscriptionDescription,
    _ => '',
  };

  Widget _buildPackageOption(PromotionPackage package) {
    final selected = package.code == _selectedPackage.code;
    final isFree = widget.freeQuotaConfigured && package.price == 0;
    return InkWell(
      onTap: _isSubmitting
          ? null
          : () => setState(() {
              _selectedPackage = package;
              _requestKey = null;
              _serverReportedInsufficientBalance = false;
            }),
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 15.h),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF111C26) : AppColor.bgSurfaceColor,
          border: Border.all(
            color: selected ? AppColor.activeColor : AppColor.borderSubtle,
          ),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppColor.activeColor : AppColor.mutedColor,
              size: 18.sp,
            ),
            12.width,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _packageLabel(package),
                    style: AppTextStyle.primaryText.copyWith(
                      color: Colors.white,
                      fontSize: 14.sp,
                    ),
                  ),
                  if (isFree) ...[
                    4.height,
                    Text(
                      'PULSUZ',
                      style: AppTextStyle.primaryText.copyWith(
                        color: AppColor.successLight,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Text(
              CurrencyFormatter.formatPrice(
                package.price,
                package.currency,
                decimalDigits: 2,
              ),
              style: AppTextStyle.primaryText.copyWith(
                color: Colors.white,
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _packageLabel(PromotionPackage package) {
    if (package.service == PromotionType.boost) {
      final repeats = package.repeatCount;
      final hours = package.intervalHours;
      if (repeats != null && hours != null) {
        return context.l10n.boostPackageLabel(repeats, hours);
      }
    }
    if (package.durationDays != null) {
      return context.l10n.planDays(package.durationDays!);
    }
    return package.name;
  }

  Widget _buildFreeBadge() => Container(
    padding: EdgeInsets.all(14.w),
    decoration: BoxDecoration(
      color: AppColor.bgSecondary,
      borderRadius: BorderRadius.circular(12.r),
    ),
    child: Text(
      'PULSUZ',
      style: AppTextStyle.primaryText.copyWith(
        color: AppColor.successLight,
        fontSize: 13.sp,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _buildBalanceNotice(AsyncSnapshot<WalletBalance> snapshot) {
    final wallet = snapshot.data;
    final insufficient =
        _serverReportedInsufficientBalance ||
        (wallet != null &&
            wallet.currency == _selectedPackage.currency &&
            wallet.balance < _selectedPackage.price);
    if (insufficient) {
      return Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: const Color(0xFF3A2525),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.promotionInsufficientBalance,
              style: AppTextStyle.primaryText.copyWith(
                color: const Color(0xFFFFB4AB),
                fontSize: 13.sp,
              ),
            ),
            8.height,
            OutlinedButton(
              onPressed: _openWallet,
              child: Text(context.l10n.topUpBalance),
            ),
          ],
        ),
      );
    }
    if (snapshot.hasError ||
        (wallet != null && wallet.currency != _selectedPackage.currency)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.genericError, style: AppTextStyle.mutedText),
          TextButton(onPressed: _reloadWallet, child: Text(context.l10n.retry)),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildFooter(AsyncSnapshot<WalletBalance> walletSnapshot) {
    final wallet = walletSnapshot.data;
    final isFree = widget.freeQuotaConfigured && _selectedPackage.price == 0;
    final canPay =
        isFree ||
        (wallet != null &&
            wallet.currency == _selectedPackage.currency &&
            wallet.balance >= _selectedPackage.price);
    final canConfirm =
        !_isSubmitting && (_serverReportedInsufficientBalance ? false : canPay);
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
      color: const Color(0xFF191D24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.amountToPay,
                  style: AppTextStyle.mutedText.copyWith(fontSize: 14.sp),
                ),
              ),
              Text(
                CurrencyFormatter.formatPrice(
                  _selectedPackage.price,
                  _selectedPackage.currency,
                  decimalDigits: 2,
                ),
                style: AppTextStyle.primaryText.copyWith(
                  color: Colors.white,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          10.height,
          SizedBox(
            width: double.infinity,
            height: 46.h,
            child: ElevatedButton(
              onPressed: canConfirm ? _confirmPromotion : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.activeColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColor.bgElevated,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: _isSubmitting
                  ? SizedBox(
                      width: 18.w,
                      height: 18.w,
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      isFree
                          ? context.l10n.activateFree
                          : context.l10n.promotionPay,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmPromotion() async {
    if (_isSubmitting) return;
    if (widget.product.id.isEmpty) {
      _showError(context.l10n.genericError);
      return;
    }
    _requestKey ??= _newUuid();
    setState(() => _isSubmitting = true);
    PromotionPurchase purchase;
    try {
      purchase = await _promotionRepository.purchaseProduct(
        productId: widget.product.id,
        packageCode: _selectedPackage.code,
        requestKey: _requestKey!,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      if (_isInsufficientBalance(error)) {
        setState(() {
          _serverReportedInsufficientBalance = true;
          _walletFuture = _walletRepository.fetchWallet();
          _isSubmitting = false;
        });
        return;
      }
      setState(() => _isSubmitting = false);
      _showError(context.l10n.localizedApiError(error));
      return;
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showError(context.l10n.localizedApiError(error));
      return;
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    var refreshFailed = false;
    try {
      await _walletRepository.fetchWallet();
    } on Exception {
      refreshFailed = true;
    }
    if (!mounted) return;
    final refreshWarning = context.l10n.promotionRefreshWarning;
    context.goAndClear(
      ListingSubmissionSuccessPage(
        product: widget.product,
        package: _selectedPackage,
        purchase: purchase,
        paidAmount: purchase.amount ?? _selectedPackage.price,
        currency: purchase.currency.isEmpty
            ? _selectedPackage.currency
            : purchase.currency,
      ),
    );
    if (refreshFailed) {
      messenger.showSnackBar(SnackBar(content: Text(refreshWarning)));
    }
  }

  bool _isInsufficientBalance(ApiException error) {
    final code = (error.code ?? '').toUpperCase();
    return error.statusCode == 400 &&
        {
          'ERROR_WALLET_INSUFFICIENT_BALANCE',
          'ERROR_INSUFFICIENT_BALANCE',
          'INSUFFICIENT_BALANCE',
        }.contains(code);
  }

  String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0'));
    final value = hex.join();
    return '${value.substring(0, 8)}-${value.substring(8, 12)}-'
        '${value.substring(12, 16)}-${value.substring(16, 20)}-'
        '${value.substring(20)}';
  }

  String _serviceName(PromotionType service) => switch (service) {
    PromotionType.vip => 'VIP',
    PromotionType.premium => 'PREMIUM',
    PromotionType.boost => 'BOOST',
    _ => '',
  };

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
