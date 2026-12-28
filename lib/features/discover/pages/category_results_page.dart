import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/config/feature_flags.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/core/widgets/bottom_navigation.dart';
import 'package:vidsell/features/cabinet/widgets/cabin_appbar.dart';
import 'package:vidsell/features/discover/models/listing_filter.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/features/discover/pages/filter_page.dart';
import 'package:vidsell/features/discover/pages/selected_items_page.dart';
import 'package:vidsell/features/discover/widgets/map_view.dart';
import 'package:vidsell/features/discover/widgets/product_card.dart';
import 'package:vidsell/features/discover/widgets/category_chip_rows.dart';
import 'package:vidsell/features/discover/repositories/subcategory_repository.dart';
import 'package:vidsell/features/discover/models/subcategory.dart';
import 'package:vidsell/features/home/repositories/home_repository.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';

class CategoryResultsPage extends StatefulWidget {
  final String title;
  final String? categoryId;
  final String? subcategoryId;
  final ListingFilter? filter;

  const CategoryResultsPage({
    super.key,
    this.title = 'Telefonlar',
    this.categoryId,
    this.subcategoryId,
    this.filter,
  });

  @override
  State<CategoryResultsPage> createState() => _CategoryResultsPageState();
}

class _CategoryResultsPageState extends State<CategoryResultsPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  late ListingFilter? _activeFilter = widget.filter;
  late final HomeRepository _homeRepository;
  late Future<List<Subcategory>> _subcategoriesFuture;
  String? _selectedSubcategoryId;
  List<Product> _allListings = const [];
  bool _isLoadingListings = true;
  String? _loadError;
  String _selectedBrand = 'all';
  String _searchQuery = '';

  int get _activeFilterCount => countActiveListingFilters(
    filter: _activeFilter,
    selectedSubcategoryId: _selectedSubcategoryId,
    selectedBrand: _selectedBrand,
    searchQuery: _searchQuery,
  );

  @override
  void initState() {
    super.initState();
    _homeRepository = context.read<HomeRepository>();
    _selectedSubcategoryId =
        _activeFilter?.subcategoryId ?? widget.subcategoryId;
    final categoryId = _activeFilter?.categoryId ?? widget.categoryId;
    _subcategoriesFuture = categoryId == null
        ? Future.value(const [])
        : context.read<SubcategoryRepository>().fetchForCategory(categoryId);
    _loadListings();
    _searchFocus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  int _generation = 0, _page = 0;
  bool _more = false, _appending = false;
  Future<void> _loadListings({
    ListingFilter? filter,
    bool append = false,
  }) async {
    final generation = ++_generation;
    final nextPage = append ? _page + 1 : 1;
    setState(() {
      _isLoadingListings = !append;
      _appending = append;
      _loadError = null;
    });
    final activeFilter = filter ?? _activeFilter;
    try {
      final page = await _homeRepository.fetchListings(
        page: nextPage,
        size: 50,
        filter: activeFilter,
        productsOnly: true,
        categoryId: activeFilter == null
            ? widget.categoryId
            : activeFilter.categoryId,
        subcategoryId: _selectedSubcategoryId,
        brand: _selectedBrand == 'all' ? null : _selectedBrand,
        cityId: activeFilter?.cityId,
        sellerType: activeFilter?.sellerType,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _page = nextPage;
        _more = !page.last && nextPage < page.totalPages;
        _appending = false;
        _allListings = [
          if (append) ..._allListings,
          ...page.items.map((item) => item.product).whereType<Product>(),
        ];
        _isLoadingListings = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      if (append) {
        setState(() => _appending = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.homeLoadError)));
        return;
      }
      setState(() {
        _loadError = context.l10n.homeLoadError;
        _isLoadingListings = false;
      });
    }
  }

  @override
  void dispose() {
    _searchFocus.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Product> get _filteredListings {
    final query = _searchQuery.toLowerCase();
    return (_activeFilter ?? const ListingFilter())
        .apply(_allListings, matchCategory: false)
        .where((item) {
          if (_selectedSubcategoryId != null &&
              item.subcategoryId?.toUpperCase() !=
                  _selectedSubcategoryId!.toUpperCase() &&
              item.subcategory?.code != _selectedSubcategoryId!.toUpperCase()) {
            return false;
          }
          if (_selectedBrand != 'all' &&
              !item.brand.toLowerCase().contains(
                _selectedBrand.toLowerCase(),
              ) &&
              !item.title.toLowerCase().contains(
                _selectedBrand.toLowerCase(),
              )) {
            return false;
          }
          if (query.isNotEmpty &&
              !item.title.toLowerCase().contains(query) &&
              !(item.city ?? '').toLowerCase().contains(query)) {
            return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  Future<void> _openFilter() async {
    final result = await context.goTo<ListingFilter>(
      FilterPage(
        initial:
            _activeFilter ??
            ListingFilter(
              categoryId: widget.categoryId,
              categoryName: widget.categoryId == null ? null : widget.title,
              subcategoryId: _selectedSubcategoryId,
            ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _activeFilter = result;
        _subcategoriesFuture = result.categoryId == null
            ? Future.value([])
            : context.read<SubcategoryRepository>().fetchForCategory(
                result.categoryId!,
              );
        _selectedSubcategoryId = result.subcategoryId;
        _selectedBrand = 'all';
      });
      _loadListings(filter: result);
    }
  }

  void _clearFilters() {
    setState(() {
      _activeFilter = ListingFilter(
        categoryId: _activeFilter?.categoryId ?? widget.categoryId,
        categoryName: _activeFilter?.categoryName ?? widget.title,
      );
      _selectedSubcategoryId = null;
      _selectedBrand = 'all';
      _searchQuery = '';
      _searchController.clear();
    });
    _loadListings();
  }

  void _openMap(List<Product> listings) {
    context.goTo(FullScreenMapPage(listings: listings), fullscreenDialog: true);
  }

  void _openFavorites() {
    context.goTo(const SelectedItemsPage());
  }

  @override
  Widget build(BuildContext context) {
    final listings = _filteredListings;
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      appBar: CabinAppbar(
        title:
            _activeFilter?.subcategoryName ??
            _activeFilter?.categoryName ??
            widget.title,
        appBarHeight: 55.h,
        spaceBetweenTitleAndDivider: 14.h,
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 24.h,
                          ),
                          child: _buildSearchBarAndActions(),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: FutureBuilder<List<Subcategory>>(
                          future: _subcategoriesFuture,
                          builder: (context, snapshot) {
                            final subcategories =
                                snapshot.data ?? const <Subcategory>[];
                            if (!shouldShowCategoryChipRow(subcategories)) {
                              return const SizedBox.shrink();
                            }
                            return CategoryChipRows(
                              categoryId: _activeFilter == null
                                  ? widget.categoryId
                                  : _activeFilter?.categoryId,
                              subcategories: subcategories,
                              selectedSubcategoryId: _selectedSubcategoryId,
                              selectedBrand: _selectedBrand,
                              onSubcategorySelected: (subcategoryId) {
                                setState(() {
                                  _selectedSubcategoryId = subcategoryId;
                                  _selectedBrand = 'all';
                                });
                                _loadListings();
                              },
                              onBrandSelected: (brand) {
                                setState(() => _selectedBrand = brand);
                                _loadListings();
                              },
                            );
                          },
                        ),
                      ),
                      if (FeatureFlags.promotionsEnabledFor(context))
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              16.w,
                              28.h,
                              16.w,
                              18.h,
                            ),
                            child: Text(
                              context.l10n.vipListings,
                              style: AppTextStyle.primaryText.copyWith(
                                color: AppColor.secondaryTextColor,
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      if (_isLoadingListings)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        )
                      else if (_loadError != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(24.w),
                            child: Column(
                              children: [
                                Text(
                                  _loadError!,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyle.primaryText.copyWith(
                                    color: AppColor.secondaryTextColor,
                                    fontSize: 13.sp,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _loadListings(),
                                  child: Text(context.l10n.retryAgain),
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (listings.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(32.w),
                            child: Column(
                              children: [
                                Text(
                                  context.l10n.noMatchingListings,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyle.primaryText.copyWith(
                                    color: AppColor.secondaryTextColor,
                                    fontSize: 13.sp,
                                  ),
                                ),
                                if (_activeFilterCount > 0)
                                  TextButton(
                                    onPressed: _clearFilters,
                                    child: Text(context.l10n.clearFilters),
                                  ),
                              ],
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          sliver: SliverGrid(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 15.w,
                                  mainAxisSpacing: 24.h,
                                  childAspectRatio: 164.w / 268.h,
                                ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) =>
                                  ProductCard(product: listings[index]),
                              childCount: listings.length,
                            ),
                          ),
                        ),
                      if (_more && !_isLoadingListings && _loadError == null)
                        SliverToBoxAdapter(
                          child: TextButton(
                            onPressed: _appending
                                ? null
                                : () => _loadListings(append: true),
                            child: Text(context.l10n.marketMore),
                          ),
                        ),
                      SliverToBoxAdapter(child: 80.height),
                    ],
                  ),
                  Positioned(bottom: 18.h, child: _buildMapButton(listings)),
                ],
              ),
            ),
            const BottomNavigation(currentNavIndex: 1),
          ],
        ),
      ),
    );
  }

  Widget _buildMapButton(List<Product> listings) {
    return Material(
      color: AppColor.activeColor,
      borderRadius: BorderRadius.circular(24.r),
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      child: InkWell(
        onTap: () => _openMap(listings),
        borderRadius: BorderRadius.circular(24.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 9.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.map_outlined, color: Colors.black, size: 18.sp),
              5.width,
              Text(
                context.l10n.map,
                style: AppTextStyle.primaryText.copyWith(
                  color: Colors.black,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBarAndActions() {
    return Row(
      children: [
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 37.h,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColor.bgSurfaceColor,
              borderRadius: BorderRadius.circular(100.r),
              border: Border.all(
                color: _searchFocus.hasFocus
                    ? AppColor.activeColor
                    : Colors.transparent,
                width: 1.2,
              ),
            ),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocus,
              onChanged: (value) => setState(() => _searchQuery = value.trim()),
              textAlignVertical: TextAlignVertical.center,
              style: AppTextStyle.primaryText.copyWith(
                color: Colors.white,
                fontSize: 14.sp,
              ),
              decoration: InputDecoration(
                hintText: context.l10n.searchProduct,
                hintStyle: AppTextStyle.primaryText.copyWith(
                  color: AppColor.tertiaryTextColor,
                  fontSize: 14.sp,
                ),
                prefixIcon: Padding(
                  padding: EdgeInsets.only(left: 14.w, right: 9.w),
                  child: Center(
                    widthFactor: 1,
                    child: SvgPicture.asset(
                      'assets/icons/search.svg',
                      width: 20.sp,
                      height: 20.sp,
                      colorFilter: const ColorFilter.mode(
                        AppColor.secondaryTextColor,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
                prefixIconConstraints: BoxConstraints(
                  minWidth: 43.w,
                  minHeight: 0,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 8.h),
              ),
            ),
          ),
        ),
        8.width,
        InkWell(
          onTap: _openFavorites,
          borderRadius: BorderRadius.circular(20.r),
          child: Padding(
            padding: EdgeInsets.all(6.w),
            child: Icon(
              Icons.favorite,
              color: const Color(0xFFEF4444),
              size: 24.sp,
            ),
          ),
        ),
        8.width,
        InkWell(
          onTap: _openFilter,
          borderRadius: BorderRadius.circular(20.r),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: EdgeInsets.all(6.w),
                child: SvgPicture.asset(
                  'assets/images/menu.svg',
                  width: 22.sp,
                  height: 22.sp,
                  colorFilter: const ColorFilter.mode(
                    AppColor.activeColor,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              if (_activeFilterCount > 0)
                Positioned(
                  right: 2.w,
                  top: 2.h,
                  child: Container(
                    padding: EdgeInsets.all(3.w),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                    constraints: BoxConstraints(
                      minWidth: 14.w,
                      minHeight: 14.w,
                    ),
                    child: Center(
                      child: Text(
                        '$_activeFilterCount',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.sp,
                          fontWeight: FontWeight.bold,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
