import 'package:vidsell/features/discover/repositories/marketplace_api.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/network/media_url.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/core/widgets/app_button.dart';
import 'package:vidsell/core/widgets/app_icon_button.dart';
import 'package:vidsell/core/widgets/bottom_navigation.dart';
import 'package:vidsell/core/services/listing_refresh_notifier.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/discover/bloc/following_cubit.dart';
import 'package:vidsell/features/discover/models/category_item.dart';
import 'package:vidsell/features/discover/models/engagement_item.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/features/discover/repositories/engagement_repository.dart';
import 'package:vidsell/features/discover/widgets/product_card.dart';
import 'package:vidsell/features/home/repositories/home_repository.dart';
import 'package:vidsell/features/home/utils/seller_listings.dart';
import 'package:vidsell/features/home/utils/active_feed_filter.dart';
import 'package:vidsell/features/messages/utils/open_chat.dart';
import 'package:vidsell/features/messages/utils/seller_phone_resolver.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/enums/report_reason.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/social/report_request.dart';
import 'package:vidsell/models/store/public_store_profile.dart';
import 'package:vidsell/models/store/store_phone_number.dart';

enum SellerProfileMode { store, individual }

class StorePage extends StatefulWidget {
  const StorePage({
    super.key,
    required this.storeName,
    this.sellerId,
    this.sellerAvatar,
    this.sellerFullName,
    this.sellerType,
  });

  final String storeName;
  final String? sellerId;
  final String? sellerAvatar;
  final String? sellerFullName;
  final SellerType? sellerType;

  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> {
  late final HomeRepository _homeRepository;
  late final BusinessRepository _businessRepository;
  List<Product> _listings = const [];
  PublicStoreProfile? _profile;
  bool _isLoadingProfile = true;
  bool _isLoadingListings = true;
  bool _isBlocked = false;
  late final Future<int?>? _responseRate = context
      .read<MarketplaceApi?>()
      ?.responseRate(widget.sellerId!);
  bool _hoursExpanded = false;
  Object? _profileError;
  Object? _listingsError;

  SellerProfileMode get _profileMode => _profile?.storeStatus == 'ACTIVE'
      ? SellerProfileMode.store
      : SellerProfileMode.individual;

  @override
  void initState() {
    super.initState();
    _homeRepository = context.read<HomeRepository>();
    _businessRepository = context.read<BusinessRepository>();
    ListingRefreshNotifier.instance.addListener(_refreshListings);
    _loadProfile();
    _loadListings();
  }

  void _refreshListings() => _loadListings();

  @override
  void dispose() {
    ListingRefreshNotifier.instance.removeListener(_refreshListings);
    super.dispose();
  }

  String? _nonEmpty(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  String _displayName(BuildContext context) {
    if (_profileMode == SellerProfileMode.store) {
      return _nonEmpty(_profile?.storeName) ??
          _nonEmpty(widget.storeName) ??
          '';
    }
    return _nonEmpty(_profile?.fullName) ??
        _nonEmpty(widget.sellerFullName) ??
        (widget.sellerType == SellerType.individual
            ? _nonEmpty(widget.storeName)
            : null) ??
        context.l10n.individualSellerLabel;
  }

  Future<void> _loadProfile() async {
    final sellerId = widget.sellerId;
    if (sellerId == null || sellerId.isEmpty) {
      if (!mounted) return;
      setState(() {
        _isLoadingProfile = false;
        _profileError = StateError('Seller ID is missing.');
      });
      return;
    }

    setState(() {
      _isLoadingProfile = true;
      _profileError = null;
    });
    try {
      final profile = await _businessRepository.fetchPublicStore(sellerId);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _isLoadingProfile = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _profile = null;
        _profileError = error;
        _isLoadingProfile = false;
      });
    }
  }

  Future<void> _loadListings() async {
    final sellerId = widget.sellerId;
    if (sellerId == null || sellerId.isEmpty) {
      setState(() {
        _listings = const [];
        _isLoadingListings = false;
      });
      return;
    }

    setState(() {
      _isLoadingListings = true;
      _listings = const [];
      _listingsError = null;
    });
    try {
      final listings = await _fetchStorefrontListings(sellerId);
      if (!mounted) return;
      setState(() {
        _listings = retainActiveProducts(listings);
        _isLoadingListings = false;
      });
    } catch (storefrontError) {
      if (kDebugMode) {
        debugPrint(
          'Storefront products unavailable for $sellerId; '
          'using seller-filtered products: $storefrontError',
        );
      }
      try {
        final listings = await _fetchSellerFilteredListings(sellerId);
        if (!mounted) return;
        setState(() {
          _listings = retainActiveProducts(listings);
          _isLoadingListings = false;
        });
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _listingsError = error;
          _isLoadingListings = false;
        });
      }
    }
  }

  Future<List<Product>> _fetchStorefrontListings(String sellerId) async {
    final listings = <Product>[];
    var pageNumber = 1;
    while (true) {
      final page = await _businessRepository.fetchPublicStoreProductPage(
        sellerId,
        page: pageNumber,
      );
      listings.addAll(page.items);
      if (page.last || page.items.isEmpty || pageNumber >= page.totalPages) {
        return listings;
      }
      pageNumber++;
    }
  }

  Future<List<Product>> _fetchSellerFilteredListings(String sellerId) async {
    final listings = <Product>[];
    var pageNumber = 1;
    while (true) {
      final page = await _homeRepository.fetchListings(
        page: pageNumber,
        size: 50,
        sellerId: sellerId,
      );
      listings.addAll(
        page.items.map((item) => item.product).whereType<Product>(),
      );
      if (page.last) return listings;
      if (page.page != pageNumber - 1 || pageNumber >= page.totalPages) {
        throw StateError('Seller listing pagination returned an invalid page.');
      }
      pageNumber++;
    }
  }

  Future<void> _toggleFollowing() async {
    final sellerId = widget.sellerId;
    final currentUserId = context.read<AuthBloc>().state.session?.user.id;
    if (sellerId == null ||
        sellerId.isEmpty ||
        isOwnSeller(currentUserId, sellerId) ||
        _profileMode != SellerProfileMode.store) {
      return;
    }
    final following = context.read<FollowingCubit>();
    try {
      await following.toggle(
        storeId: sellerId,
        enabled: !following.isFollowing(sellerId),
        item: EngagementItem(
          id: sellerId,
          title: _displayName(context),
          imageUrl: _profile?.logoUrl,
          subtitle: _displayName(context),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.localizedApiError(error))),
      );
    }
  }

  Future<void> _toggleBlocked() async {
    final sellerId = widget.sellerId;
    final currentUserId = context.read<AuthBloc>().state.session?.user.id;
    if (sellerId == null ||
        sellerId.isEmpty ||
        isOwnSeller(currentUserId, sellerId)) {
      return;
    }
    try {
      final shouldBlock = !_isBlocked;
      final repository = context.read<EngagementRepository>();
      if (shouldBlock) {
        await repository.blockUser(sellerId);
      } else {
        await repository.unblockUser(sellerId);
      }
      if (mounted) setState(() => _isBlocked = shouldBlock);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.localizedApiError(error))),
      );
    }
  }

  Future<void> _reportUser() async {
    final sellerId = widget.sellerId;
    final currentUserId = context.read<AuthBloc>().state.session?.user.id;
    if (sellerId == null ||
        sellerId.isEmpty ||
        isOwnSeller(currentUserId, sellerId)) {
      return;
    }
    try {
      await context.read<EngagementRepository>().reportUser(
        userId: sellerId,
        request: const ReportRequest(reason: ReportReason.other),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.userReportSubmitted)),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.localizedApiError(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.select<AuthBloc, String?>(
      (bloc) => bloc.state.session?.user.id,
    );
    final isOwnProfile = isOwnSeller(currentUserId, widget.sellerId);
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildTopBar(isOwnProfile: isOwnProfile),
            Expanded(
              child: _isBlocked
                  ? Center(child: Text(context.l10n.blockedSeller))
                  : SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: 14.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildCoverAndAvatar(),
                          12.height,
                          _buildProfileHeader(),
                          if (_isLoadingProfile) ...[
                            12.height,
                            const LinearProgressIndicator(),
                          ] else if (_profileError != null) ...[
                            8.height,
                            TextButton(
                              onPressed: _loadProfile,
                              child: Text(context.l10n.homeLoadError),
                            ),
                          ],
                          if (!isOwnProfile &&
                              widget.sellerId?.isNotEmpty == true) ...[
                            16.height,
                            _buildActionButtons(isOwnProfile: isOwnProfile),
                          ],
                          if (_profileMode == SellerProfileMode.store &&
                              widget.sellerId?.isNotEmpty == true)
                            FutureBuilder<int?>(
                              future: _responseRate,
                              builder: (context, snapshot) => snapshot.hasData
                                  ? Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: Text(
                                        '${context.l10n.sellerResponseRate} · ${snapshot.data}%',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          if (_hasStats) ...[16.height, _buildStatsRow()],
                          if (_profileMode == SellerProfileMode.store) ...[
                            if (_hasInfoRows) ...[
                              16.height,
                              _buildInfoCard(isOwnProfile: isOwnProfile),
                            ],
                            if (_nonEmpty(_profile?.description) != null) ...[
                              16.height,
                              _buildAbout(_profile!.description!.trim()),
                            ],
                          ],
                          if (_showListingsSection) ...[
                            20.height,
                            _buildListingsSection(isOwnProfile: isOwnProfile),
                          ],
                          24.height,
                        ],
                      ),
                    ),
            ),
            const BottomNavigation(currentNavIndex: 1),
          ],
        ),
      ),
    );
  }

  int? get _listingCount {
    if (widget.sellerId?.isNotEmpty != true ||
        _isLoadingListings ||
        _listingsError != null) {
      return null;
    }
    return _listings.length;
  }

  bool get _hasStats =>
      _listingCount != null ||
      _profile?.followers != null ||
      _profile?.views != null;

  bool get _hasWorkingHours =>
      _profileMode == SellerProfileMode.store &&
      (_profile?.open24Hours == true ||
          _profile?.isOpen != null ||
          _nonEmpty(_profile?.opensAt) != null ||
          _nonEmpty(_profile?.closesAt) != null ||
          (_profile?.workingHours.isNotEmpty ?? false));

  bool get _hasInfoRows =>
      _profileMode == SellerProfileMode.store &&
      (_nonEmpty(_profile?.address) != null ||
          _nonEmpty(_profile?.legalTitle) != null ||
          _nonEmpty(_profile?.city) != null ||
          (_profile?.phoneNumbers.isNotEmpty ?? false) ||
          _nonEmpty(_profile?.contactEmail) != null ||
          _nonEmpty(_profile?.shortNumber) != null ||
          _hasWorkingHours);

  bool get _showListingsSection =>
      _isLoadingListings || _listingsError != null || _listings.isNotEmpty;

  Widget _buildTopBar({required bool isOwnProfile}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20.r),
            onTap: context.goBack,
            child: Padding(
              padding: EdgeInsets.all(6.w),
              child: Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 18.sp,
              ),
            ),
          ),
          const Spacer(),
          if (!isOwnProfile)
            AppIconButton(
              width: 24.w,
              height: 24.h,
              radius: 100.r,
              iconPath: 'assets/icons/qlementine-icons_menu-dots-16.svg',
              backgroundColor: AppColor.primaryColor.withValues(alpha: 0.4),
              onPressed: _showUserActions,
            ),
          // TODO(api): There is no public-store sharing endpoint.
        ],
      ),
    );
  }

  void _showUserActions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF151921),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                _isBlocked ? Icons.person_add_alt_1 : Icons.block,
                color: Colors.white,
              ),
              title: Text(
                _isBlocked ? context.l10n.unblockUser : context.l10n.blockUser,
                style: AppTextStyle.primaryText.copyWith(color: Colors.white),
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _toggleBlocked();
              },
            ),
            ListTile(
              leading: const Icon(Icons.flag_outlined, color: Colors.white),
              title: Text(
                context.l10n.reportUser,
                style: AppTextStyle.primaryText.copyWith(color: Colors.white),
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _reportUser();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverAndAvatar() {
    final isStore = _profileMode == SellerProfileMode.store;
    final bannerUrl = isStore ? _nonEmpty(_profile?.bannerUrl) : null;
    final avatarUrl = isStore
        ? _nonEmpty(_profile?.logoUrl)
        : _nonEmpty(_profile?.avatarUrl ?? widget.sellerAvatar);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12.r),
          child: SizedBox(
            height: 110.h,
            width: double.infinity,
            child: bannerUrl == null
                ? const ColoredBox(color: Color(0xFF1C222E))
                : _buildProfileImage(
                    bannerUrl,
                    BoxFit.cover,
                    const ColoredBox(color: Color(0xFF1C222E)),
                  ),
          ),
        ),
        Positioned(
          bottom: -28.h,
          left: 8.w,
          child: Container(
            width: 68.w,
            height: 68.h,
            decoration: BoxDecoration(
              color: const Color(0xFF252C39),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: AppColor.primaryColor, width: 3.w),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9.r),
              child: avatarUrl == null
                  ? Icon(
                      isStore ? Icons.storefront : Icons.person_outline,
                      color: Colors.white54,
                      size: 30.sp,
                    )
                  : _buildProfileImage(
                      avatarUrl,
                      BoxFit.cover,
                      Icon(
                        isStore ? Icons.storefront : Icons.person_outline,
                        color: Colors.white54,
                        size: 30.sp,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  String? _mediaUrl(String? value) {
    if (_nonEmpty(value) == null) return null;
    return resolveMediaUrl(value) ?? value;
  }

  Widget _buildProfileImage(String path, BoxFit fit, Widget fallback) {
    final uri = Uri.tryParse(path);
    final isAbsolutePath =
        RegExp(r'^[A-Za-z]:[\\/]').hasMatch(path) ||
        (path.startsWith('/') && uri?.scheme == null);
    final file = uri?.scheme == 'file'
        ? File.fromUri(uri!)
        : isAbsolutePath && File(path).existsSync()
        ? File(path)
        : null;
    if (file != null) {
      return Image.file(file, fit: fit, errorBuilder: (_, _, _) => fallback);
    }
    return Image.network(
      _mediaUrl(path) ?? path,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }

  Widget _buildProfileHeader() {
    final isStore = _profileMode == SellerProfileMode.store;
    final category = isStore ? _localizedCategory(context) : null;
    final name = _displayName(context);
    return Padding(
      padding: EdgeInsets.only(left: 8.w, top: 32.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isStore)
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: name),
                  if (category != null)
                    TextSpan(
                      text: ' · $category',
                      style: AppTextStyle.primaryText.copyWith(
                        color: Colors.white60,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.primaryText.copyWith(
                color: Colors.white,
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
              ),
            )
          else
            Text(
              name,
              style: AppTextStyle.primaryText.copyWith(
                color: Colors.white,
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (!isStore && name != context.l10n.individualSellerLabel)
            Padding(
              padding: EdgeInsets.only(top: 4.h),
              child: Text(
                context.l10n.individualSellerLabel,
                style: AppTextStyle.primaryText.copyWith(
                  color: Colors.white60,
                  fontSize: 13.sp,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String? _localizedCategory(BuildContext context) {
    final codes = _profile?.categories.isNotEmpty == true
        ? _profile!.categories
        : [_nonEmpty(_profile?.category)].whereType<String>().toList();
    final labels = codes
        .map((code) {
          final category = CategoryItem.categories
              .where((item) => item.apiCode == code.toUpperCase())
              .firstOrNull;
          return category?.localizedLabel(context.l10n);
        })
        .whereType<String>()
        .toList(growable: false);
    return labels.isEmpty ? null : labels.join(', ');
  }

  Widget _buildActionButtons({required bool isOwnProfile}) {
    final sellerId = widget.sellerId;
    final showFollow = !isOwnProfile && _profileMode == SellerProfileMode.store;
    final isFollowing =
        showFollow &&
        sellerId != null &&
        context.watch<FollowingCubit>().isFollowing(sellerId);
    return Row(
      children: [
        if (showFollow) ...[
          Expanded(
            child: AppButton(
              side: const BorderSide(color: AppColor.activeColor),
              text: isFollowing
                  ? context.l10n.followingStatus
                  : context.l10n.follow,
              onPressed: _toggleFollowing,
              color: isFollowing
                  ? Colors.white.withValues(alpha: 0.1)
                  : AppColor.activeColor,
              textColor: isFollowing ? AppColor.activeColor : Colors.white,
              height: 44.h,
              icon: isFollowing ? null : Icons.add,
            ),
          ),
          10.width,
        ],
        Expanded(
          child: AppButton(
            text: context.l10n.sellerMessage,
            onPressed: () => openChat(
              context,
              otherUserId: widget.sellerId ?? '',
              otherUserName: _displayName(context),
              otherUserAvatar: _profile?.avatarUrl ?? widget.sellerAvatar,
              sellerIsStore: _profileMode == SellerProfileMode.store,
            ),
            color: Colors.transparent,
            textColor: AppColor.activeColor,
            side: const BorderSide(color: AppColor.activeColor),
            height: 44.h,
            icon: Icons.send_outlined,
            iconTrailing: true,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow() {
    final entries = <(int, String)>[
      if (_listingCount case final int count)
        (count, context.l10n.listingCount),
      if (_profile?.followers case final int followers)
        (followers, context.l10n.followers),
      if (_profile?.views case final int views) (views, context.l10n.views),
    ];
    return Row(
      children: [
        for (var index = 0; index < entries.length; index++) ...[
          if (index > 0) 8.width,
          Expanded(child: _statCard(entries[index].$1, entries[index].$2)),
        ],
      ],
    );
  }

  Widget _statCard(int value, String label) => Container(
    padding: EdgeInsets.symmetric(vertical: 12.h),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(12.r),
    ),
    child: Column(
      children: [
        Text(
          '$value',
          style: AppTextStyle.primaryText.copyWith(
            color: Colors.white,
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        2.height,
        Text(
          label,
          style: AppTextStyle.primaryText.copyWith(
            color: Colors.white60,
            fontSize: 11.sp,
          ),
        ),
      ],
    ),
  );

  Widget _buildInfoCard({required bool isOwnProfile}) {
    final profile = _profile!;
    final address = [
      _nonEmpty(profile.city),
      _nonEmpty(profile.address),
    ].whereType<String>().join(', ');
    final rows =
        <({IconData icon, String label, String value, VoidCallback? onTap})>[
          if (address.isNotEmpty)
            (
              icon: Icons.location_on_outlined,
              label: context.l10n.storeAddress,
              value: address,
              onTap: null,
            ),
          if (_nonEmpty(profile.legalTitle) case final String legalTitle)
            (
              icon: Icons.business_outlined,
              label: context.l10n.legalTitle,
              value: legalTitle,
              onTap: null,
            ),
          for (final phone in profile.phoneNumbers)
            (
              icon: Icons.call_outlined,
              label: context.l10n.phone,
              value: '${phone.countryCode} ${phone.phoneNumber}',
              onTap: isOwnProfile ? null : () => _callStorePhone(phone),
            ),
          if (_nonEmpty(profile.contactEmail) case final String email)
            (
              icon: Icons.email_outlined,
              label: context.l10n.email,
              value: email,
              onTap: null,
            ),
          if (_nonEmpty(profile.shortNumber) case final String shortNumber)
            (
              icon: Icons.dialpad_outlined,
              label: context.l10n.shortNumber,
              value: shortNumber,
              onTap: null,
            ),
        ];
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          children: [
            for (final row in rows)
              _buildInfoRow(row.icon, row.label, row.value, onTap: row.onTap),
            if (_hasWorkingHours) _buildWorkingHoursRow(profile),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value, {
    VoidCallback? onTap,
  }) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                3.height,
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

  Future<void> _callStorePhone(StorePhoneNumber phone) async {
    await callResolvedSeller(
      context,
      ResolvedSellerPhones(phones: [phone], isStore: true),
      sellerId: widget.sellerId,
    );
  }

  Widget _buildWorkingHoursRow(PublicStoreProfile profile) {
    final rows = _localizedWorkingHours(profile);
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.only(left: 30.w, bottom: 8.h),
        initiallyExpanded: _hoursExpanded,
        onExpansionChanged: (expanded) =>
            setState(() => _hoursExpanded = expanded),
        leading: Icon(
          Icons.access_time,
          color: AppColor.activeColor,
          size: 20.sp,
        ),
        title: Text(
          context.l10n.workHours,
          style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
        ),
        subtitle: Padding(
          padding: EdgeInsets.only(top: 3.h),
          child: Text(
            _businessHoursSummary(profile),
            style: AppTextStyle.primaryText.copyWith(
              color: Colors.white,
              fontSize: 14.sp,
            ),
          ),
        ),
        children: [
          for (final row in rows)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 3.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      row.$1,
                      style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
                    ),
                  ),
                  Text(
                    row.$2,
                    style: AppTextStyle.primaryText.copyWith(
                      color: Colors.white,
                      fontSize: 12.sp,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _businessHoursSummary(PublicStoreProfile profile) {
    if (profile.open24Hours == true) return context.l10n.open247;
    final opens = _formatTime(_nonEmpty(profile.opensAt));
    final closes = _formatTime(_nonEmpty(profile.closesAt));
    if (profile.isOpen == false) {
      return opens == null
          ? context.l10n.storeClosed
          : '${context.l10n.storeClosed} · ${context.l10n.storeOpensAt(opens)}';
    }
    if (profile.isOpen == true) {
      return closes == null
          ? context.l10n.openNow
          : '${context.l10n.openNow} · ${context.l10n.openUntil(closes)}';
    }
    if (opens != null && closes != null) return '$opens – $closes';
    if (opens != null) return context.l10n.storeOpensAt(opens);
    if (closes != null) return context.l10n.openUntil(closes);
    return context.l10n.workHours;
  }

  List<(String, String)> _localizedWorkingHours(PublicStoreProfile profile) {
    final rows = <(String, String)>[];
    for (final hour in profile.workingHours) {
      final day = _localizedDay(context, hour['day']?.toString());
      if (day == null) continue;
      final opens = _formatTime(_nonEmpty(hour['opens']?.toString()));
      final closes = _formatTime(_nonEmpty(hour['closes']?.toString()));
      final schedule = [opens, closes].whereType<String>().join(' – ');
      if (schedule.isNotEmpty) rows.add((day, schedule));
    }
    return rows;
  }

  String? _localizedDay(BuildContext context, String? rawDay) {
    final day = rawDay
        ?.trim()
        .toLowerCase()
        .replaceAll('.', '')
        .replaceAll('-', ' ');
    if (day == null || day.isEmpty) return null;
    final l10n = context.l10n;
    return switch (day) {
      'monday' ||
      'mon' ||
      'pazartesi' ||
      'bazar ertəsi' ||
      'bazar ertesi' => l10n.weekdayMonday,
      'tuesday' ||
      'tue' ||
      'tues' ||
      'salı' ||
      'çərşənbə axşamı' => l10n.weekdayTuesday,
      'wednesday' || 'wed' || 'çarşamba' || 'çərşənbə' => l10n.weekdayWednesday,
      'thursday' ||
      'thu' ||
      'thur' ||
      'thurs' ||
      'perşembe' ||
      'cümə axşamı' => l10n.weekdayThursday,
      'friday' || 'fri' || 'cuma' || 'cümə' => l10n.weekdayFriday,
      'saturday' || 'sat' || 'cumartesi' || 'şənbə' => l10n.weekdaySaturday,
      'sunday' || 'sun' || 'pazar' || 'bazar' => l10n.weekdaySunday,
      _ => null,
    };
  }

  String? _formatTime(String? value) {
    if (value == null) return null;
    final parts = value.split(':');
    return parts.length >= 2 ? '${parts[0]}:${parts[1]}' : value;
  }

  Widget _buildAbout(String description) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(12.w),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(14.r),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.accountAbout,
          style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
        ),
        4.height,
        Text(
          description,
          style: AppTextStyle.primaryText.copyWith(
            color: Colors.white,
            fontSize: 14.sp,
            height: 1.4,
          ),
        ),
      ],
    ),
  );

  Widget _buildListingsSection({required bool isOwnProfile}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.storeListings,
          style: AppTextStyle.primaryText.copyWith(
            color: Colors.white,
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        14.height,
        if (_isLoadingListings)
          const Center(child: CircularProgressIndicator())
        else if (_listingsError != null)
          Center(
            child: TextButton(
              onPressed: _loadListings,
              child: Text(
                context.l10n.homeLoadError,
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12.w,
              mainAxisSpacing: 12.h,
              childAspectRatio: 0.62,
            ),
            itemCount: _listings.length,
            itemBuilder: (context, index) => ProductCard(
              product: _listings[index],
              showFavoriteButton: !isOwnProfile,
            ),
          ),
      ],
    );
  }
}
