import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/core/widgets/app_button.dart';
import 'package:vidsell/core/widgets/bottom_navigation.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/cabinet/pages/business_edit_profile_page.dart';
import 'package:vidsell/features/cabinet/widgets/store_status_banner.dart';
import 'package:vidsell/features/cabinet/widgets/cabin_appbar.dart';
import 'package:vidsell/features/discover/models/store_draft.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/features/home/page/store_page.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:vidsell/models/store/my_store.dart';
import 'package:vidsell/models/store/store.dart';
import 'package:vidsell/core/network/media_url.dart';

class BusinessProfilePage extends StatelessWidget {
  const BusinessProfilePage({super.key, required Store account})
    : _publicStore = account,
      _ownerStore = null,
      _draft = null;

  const BusinessProfilePage.owner({
    super.key,
    required MyStore store,
    StoreDraft? draft,
  }) : _ownerStore = store,
       _publicStore = null,
       _draft = draft;

  const BusinessProfilePage.public({super.key, required Store store})
    : _publicStore = store,
      _ownerStore = null,
      _draft = null;

  final MyStore? _ownerStore;
  final Store? _publicStore;
  final StoreDraft? _draft;

  String get _name => _ownerStore?.displayName ?? _publicStore!.displayName;
  String? get _logo => _ownerStore != null
      ? _draft?.logoPath ?? _ownerStore.logoUrl
      : _publicStore!.logoUrl;
  String? get _banner => _ownerStore != null
      ? _draft?.bannerPath ?? _ownerStore.bannerUrl
      : _publicStore!.bannerUrl;
  String get _description =>
      _ownerStore?.description ?? _publicStore!.description;
  List<String> get _phoneNumbers {
    final numbers = <String>[
      if (_ownerStore?.phoneDisplay.trim().isNotEmpty == true)
        _ownerStore!.phoneDisplay.trim(),
      if (_draft?.mainPhone.trim().isNotEmpty == true) _draft!.mainPhone.trim(),
      ...?_draft?.additionalPhones
          .map((phone) => phone.trim())
          .where((phone) => phone.isNotEmpty),
      if (_ownerStore == null && _publicStore!.phoneDisplay.trim().isNotEmpty)
        _publicStore.phoneDisplay.trim(),
    ];
    return numbers.toSet().toList(growable: false);
  }

  String get _address => [
    _firstNonEmpty([_draft?.city, _ownerStore?.city, _publicStore?.city]),
    _firstNonEmpty([
      _draft?.address,
      _ownerStore?.address,
      _publicStore?.address,
    ]),
  ].where((part) => part.isNotEmpty).join(', ');

  String _firstNonEmpty(Iterable<String?> values) => values
      .map((value) => value?.trim() ?? '')
      .firstWhere((value) => value.isNotEmpty, orElse: () => '');

  String get _email => _draft?.email.trim() ?? '';
  String get _legalTitle => _firstNonEmpty([
    _draft?.legalTitle,
    _ownerStore?.legalTitle,
    _publicStore?.legalTitle,
  ]);
  String get _shortNumber => _draft?.shortNumber.trim() ?? '';
  String? get _openUntil =>
      _ownerStore != null ? _ownerStore.openUntil : _publicStore!.openUntil;
  String _workingHours(BuildContext context) {
    final draft = _draft;
    if (draft != null) {
      if (draft.alwaysOpen) return context.l10n.openHours247Description;
      final days = draft.openDays.join(', ');
      final hours = '${draft.openingTime}-${draft.closingTime}';
      return days.isEmpty ? hours : '$days · $hours';
    }
    return _ownerStore?.workingHoursDisplay ??
        _publicStore!.workingHoursDisplay;
  }

  bool? get _isOpen => _ownerStore?.isOpen ?? _publicStore!.isOpen;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      appBar: CabinAppbar(title: context.l10n.storeProfile),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.only(bottom: 16.h),
                children: [
                  _buildStoreHeader(),
                  46.height,
                  Padding(
                    padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 14.h),
                    child: Text(
                      _name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.primaryText.copyWith(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (_ownerStore != null) ...[
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12.w),
                      child: StoreStatusBanner(store: _ownerStore),
                    ),
                    8.height,
                  ],
                  14.height,
                  _buildContactCard(context),
                  if (_description.trim().isNotEmpty) ...[
                    8.height,
                    _buildAboutCard(context),
                  ],
                ],
              ),
            ),
            _buildActions(context),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavigation(currentNavIndex: 4),
    );
  }

  Widget _buildStoreHeader() {
    return SizedBox(
      height: 94.h,
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child:
                _buildStoreImage(_banner) ??
                const ColoredBox(color: Color(0xFF252D3A)),
          ),
          Positioned(
            left: 12.w,
            top: 56.h,
            child: Container(
              width: 74.r,
              height: 74.r,
              decoration: BoxDecoration(
                color: AppColor.bgSurfaceColor,
                border: Border.all(color: AppColor.primaryColor, width: 3.r),
              ),
              child:
                  _buildStoreImage(_logo) ??
                  const ColoredBox(color: Color(0xFF252D3A)),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _buildStoreImage(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    final file = File(path);
    if (file.isAbsolute) {
      return Image.file(
        file,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF252D3A)),
      );
    }
    final resolved = resolveMediaUrl(path) ?? path;
    return Image.network(
      resolved,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF252D3A)),
    );
  }

  Widget _buildContactCard(BuildContext context) {
    final workingHours = _workingHours(context);
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 10.w),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColor.bgSecondary,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        children: [
          if (_address.isNotEmpty)
            _buildInfoRow(
              context,
              Icons.location_on_outlined,
              context.l10n.storeAddress,
              _address,
            ),
          for (final phone in _phoneNumbers)
            _buildInfoRow(
              context,
              Icons.call_outlined,
              context.l10n.phone,
              phone,
            ),
          if (_email.isNotEmpty)
            _buildInfoRow(
              context,
              Icons.email_outlined,
              context.l10n.email,
              _email,
            ),
          if (_legalTitle.isNotEmpty)
            _buildInfoRow(
              context,
              Icons.business_outlined,
              context.l10n.legalTitle,
              _legalTitle,
            ),
          if (_shortNumber.isNotEmpty)
            _buildInfoRow(
              context,
              Icons.dialpad_outlined,
              context.l10n.shortNumber,
              _shortNumber,
            ),
          if (workingHours.isNotEmpty)
            _buildInfoRow(
              context,
              Icons.access_time,
              context.l10n.workHours,
              workingHours,
            ),
          if (_isOpen != null)
            _buildInfoRow(
              context,
              Icons.storefront_outlined,
              context.l10n.storeProfile,
              _isOpen!
                  ? (_openUntil?.trim().isNotEmpty == true
                        ? context.l10n.openUntil(_openUntil!)
                        : context.l10n.openNow)
                  : context.l10n.storeClosed,
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: 52.h),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 6.h),
        child: Row(
          children: [
            Icon(icon, color: AppColor.activeColor, size: 20.sp),
            10.width,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
                  ),
                  2.height,
                  Text(
                    value,
                    style: AppTextStyle.primaryText.copyWith(
                      color: Colors.white,
                      fontSize: 14.sp,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutCard(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 10.w),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColor.bgSecondary,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.accountAbout,
            style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
          ),
          3.height,
          Text(
            _description,
            style: AppTextStyle.primaryText.copyWith(
              color: Colors.white,
              fontSize: 14.sp,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    if (_ownerStore != null) {
      return Padding(
        padding: EdgeInsets.fromLTRB(10.w, 0, 10.w, 8.h),
        child: Row(
          children: [
            Expanded(
              child: AppButton(
                text: context.l10n.edit,
                height: 52.h,
                onPressed: () {
                  final draft =
                      _draft ?? context.read<BusinessRepository>().currentDraft;
                  context.goTo(
                    BusinessEditProfilePage(store: _ownerStore, draft: draft),
                  );
                },
              ),
            ),
            8.width,
            Expanded(
              child: AppButton(
                text: context.l10n.myStore,
                height: 52.h,
                color: AppColor.primaryColor,
                textColor: AppColor.activeColor,
                side: const BorderSide(color: AppColor.activeColor),
                onPressed: () {
                  final sellerId = context
                      .read<AuthBloc>()
                      .state
                      .session
                      ?.user
                      .id;
                  if (sellerId == null || sellerId.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.l10n.genericError)),
                    );
                    return;
                  }
                  context.goTo(
                    StorePage(
                      storeName: _name,
                      sellerId: sellerId,
                      sellerFullName: context
                          .read<AuthBloc>()
                          .state
                          .session
                          ?.user
                          .fullName,
                      sellerType: SellerType.store,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(10.w, 0, 10.w, 8.h),
      child: SizedBox(
        width: double.infinity,
        child: AppButton(
          text: context.l10n.close,
          icon: Icons.arrow_back,
          height: 52.h,
          onPressed: Navigator.of(context).pop,
        ),
      ),
    );
  }
}
