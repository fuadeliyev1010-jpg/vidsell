import 'package:vidsell/features/home/page/store_page.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/core/widgets/bottom_navigation.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/models/store/store.dart';

import 'package:vidsell/l10n/app_localizations_extensions.dart';

class StoresPage extends StatefulWidget {
  const StoresPage({super.key});

  @override
  State<StoresPage> createState() => _StoresPageState();
}

class _StoresPageState extends State<StoresPage> {
  String _query = '';
  late final BusinessRepository _repository;
  List<Store> _stores = const [];
  bool _isLoading = true;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    _repository = context.read<BusinessRepository>();
    _loadStores();
  }

  Future<void> _loadStores() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final stores = await _repository.fetchPublicStores();
      if (!mounted) return;
      setState(() {
        _stores = stores;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredStores = _stores
        .where(
          (store) => store.name.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();

    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 10.h),
              child: Row(
                children: [
                  InkWell(
                    onTap: context.goBack,
                    borderRadius: BorderRadius.circular(20.r),
                    child: Padding(
                      padding: EdgeInsets.all(4.w),
                      child: Icon(
                        Icons.arrow_back_ios_new,
                        color: AppColor.secondaryTextColor,
                        size: 17.sp,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      context.l10n.stores,
                      textAlign: TextAlign.center,
                      style: AppTextStyle.primaryText.copyWith(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox(width: 25.w),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                style: AppTextStyle.primaryText.copyWith(fontSize: 11.sp),
                decoration: InputDecoration(
                  hintText: context.l10n.storeSearch,
                  hintStyle: AppTextStyle.primaryText.copyWith(
                    color: AppColor.mutedColor,
                    fontSize: 11.sp,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: AppColor.mutedColor,
                    size: 18.sp,
                  ),
                  filled: true,
                  fillColor: AppColor.bgSurfaceColor,
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20.r),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            8.height,
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _loadError != null
                  ? Center(
                      child: _loadError is UnsupportedError
                          ? Text(
                              context.l10n.storeDirectoryUnavailable,
                              textAlign: TextAlign.center,
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  context.l10n.genericError,
                                  textAlign: TextAlign.center,
                                ),
                                TextButton(
                                  onPressed: _loadStores,
                                  child: Text(context.l10n.retry),
                                ),
                              ],
                            ),
                    )
                  : filteredStores.isEmpty
                  ? Center(child: Text(context.l10n.noResults))
                  : ListView.builder(
                      padding: EdgeInsets.symmetric(horizontal: 12.w),
                      itemCount: filteredStores.length,
                      itemBuilder: (context, index) => InkWell(
                        onTap: () {
                          final store = filteredStores[index];
                          context.goTo(
                            StorePage(
                              storeName: store.name,
                              sellerId: store.id,
                              sellerAvatar: store.logoUrl,
                              sellerType: SellerType.store,
                            ),
                          );
                        },
                        child: _buildStoreTile(filteredStores[index]),
                      ),
                    ),
            ),
            const BottomNavigation(currentNavIndex: 1),
          ],
        ),
      ),
    );
  }

  Widget _buildStoreTile(Store store) {
    return Container(
      height: 61.h,
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColor.bgSurfaceColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17.r,
            backgroundColor: AppColor.bgElavated,
            foregroundImage: store.logoUrl?.startsWith('http') == true
                ? NetworkImage(store.logoUrl!)
                : null,
            child: Icon(
              Icons.storefront_outlined,
              color: AppColor.secondaryTextColor,
              size: 18.sp,
            ),
          ),
          10.width,
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.primaryText.copyWith(fontSize: 11.sp),
                ),
                2.height,
                Text(
                  _localizedDescription(store.description),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.primaryText.copyWith(
                    color: AppColor.secondaryTextColor,
                    fontSize: 8.sp,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.white70),
        ],
      ),
    );
  }

  String _localizedDescription(String description) => switch (description) {
    'mockStoreDescriptionHome' => context.l10n.mockStoreDescriptionHome,
    'mockStoreDescriptionTech' => context.l10n.mockStoreDescriptionTech,
    'mockStoreDescriptionFashion' => context.l10n.mockStoreDescriptionFashion,
    'mockStoreDescriptionAuto' => context.l10n.mockStoreDescriptionAuto,
    'mockStoreDescriptionGarden' => context.l10n.mockStoreDescriptionGarden,
    'mockStoreDescriptionTools' => context.l10n.mockStoreDescriptionTools,
    'mockStoreDescriptionBaby' => context.l10n.mockStoreDescriptionBaby,
    'mockStoreDescriptionBooks' => context.l10n.mockStoreDescriptionBooks,
    _ => description,
  };
}
