import 'package:vidsell/models/enums/product_condition.dart';
import 'package:vidsell/features/new_listing/pages/edit_listing_page.dart'
    show conditionName;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/widgets/turkey_city_picker.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/features/discover/models/category_item.dart';
import 'package:vidsell/features/discover/models/listing_filter.dart';
import 'package:vidsell/features/discover/pages/category_picker_page.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:vidsell/l10n/app_localizations.dart';

import 'package:vidsell/l10n/app_localizations_extensions.dart';

const sellerTypeFilterOptions = [SellerType.individual, SellerType.store];

String sellerTypeFilterLabel(
  SellerType type,
  AppLocalizations l10n, {
  Map<String, Map<String, String>> apiLabels = const {},
  String languageCode = 'tr',
}) {
  final language = languageCode == 'en' ? 'labelEn' : 'labelTr';
  final apiLabel = apiLabels[type.code]?[language]?.trim();
  if (apiLabel?.isNotEmpty == true) return apiLabel!;
  return switch (type) {
    SellerType.individual => l10n.sellerTypeIndividual,
    SellerType.store => l10n.sellerTypeStore,
    SellerType.unknown => l10n.sellerTypeStore,
  };
}

class FilterPage extends StatefulWidget {
  final CategoryItem? category;
  final ListingFilter? initial;
  const FilterPage({super.key, this.category, this.initial});

  @override
  State<FilterPage> createState() => _FilterPageState();
}

class _FilterPageState extends State<FilterPage> {
  final TextEditingController _minController = TextEditingController();
  final TextEditingController _maxController = TextEditingController();

  final _brand = TextEditingController(),
      _model = TextEditingController(),
      _color = TextEditingController(),
      _storage = TextEditingController();
  ProductCondition? _condition;
  String? _selectedCategoryId;
  String? _selectedCategoryName;
  String? _selectedSubcategoryId;
  String? _selectedSubcategory;
  String? _selectedCityId;
  String? _selectedCity;
  SortOption _selectedSort = SortOption.recommended;
  SellerType? _selectedSellerType;
  Map<String, Map<String, String>> _sellerTypeLabels = const {};

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.category?.id;
    _selectedCategoryName = widget.category?.label;
    final f = widget.initial;
    if (f != null) {
      _selectedCategoryId = f.categoryId ?? widget.category?.id;
      _selectedCategoryName = f.categoryName ?? widget.category?.label;
      _selectedSubcategoryId = f.subcategoryId;
      _selectedSubcategory = f.subcategoryName;
      _selectedCityId = f.cityId;
      _selectedCity = f.cityName;
      _selectedSort = f.sort;
      _selectedSellerType = f.sellerType;
      _minController.text = f.minPrice?.toString() ?? '';
      _maxController.text = f.maxPrice?.toString() ?? '';
      _brand.text = f.brand ?? '';
      _model.text = f.model ?? '';
      _color.text = f.color ?? '';
      _storage.text = f.storage ?? '';
      _condition = f.condition;
    }
    _loadSellerTypeLabels();
  }

  Future<void> _loadSellerTypeLabels() async {
    if (context.read<AppConfig>().useMockBackend) return;
    try {
      final enumData = await context.read<ApiClient>().getEnumCatalog();
      final groups = enumData['groups'] is Map
          ? Map<String, dynamic>.from(enumData['groups'] as Map)
          : enumData;
      final values = groups['productSellerType'];
      if (values is! List) {
        throw StateError('The productSellerType enum group is missing.');
      }
      final labels = <String, Map<String, String>>{};
      for (final item in values) {
        if (item is Map && item['value'] is String) {
          final code = (item['value'] as String).toUpperCase();
          labels[code] = {
            if (item['labelTr'] is String) 'labelTr': item['labelTr'] as String,
            if (item['labelEn'] is String) 'labelEn': item['labelEn'] as String,
          };
        }
      }
      if (mounted) setState(() => _sellerTypeLabels = labels);
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[FilterPage] Could not load seller type labels: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    }
  }

  void _resetFilters() {
    setState(() {
      _brand.clear();
      _model.clear();
      _color.clear();
      _storage.clear();
      _condition = null;
      _minController.clear();
      _maxController.clear();
      _selectedCategoryId = widget.category?.id;
      _selectedCategoryName = widget.category?.label;
      _selectedSubcategoryId = null;
      _selectedSubcategory = null;
      _selectedCityId = null;
      _selectedCity = null;
      _selectedSort = SortOption.recommended;
      _selectedSellerType = null;
    });
  }

  Future<void> _pickCity() async {
    final selected = await showTurkeyCityPicker(
      context,
      selectedCity: _selectedCity,
    );
    if (selected != null && mounted) {
      setState(() {
        _selectedCityId = selected.id;
        _selectedCity = selected.name;
      });
    }
  }

  void _applyFilters() {
    double? price(TextEditingController c) =>
        double.tryParse(c.text.trim().replaceAll(',', '.'));
    String? value(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final minPrice = price(_minController), maxPrice = price(_maxController);
    if ([_minController, _maxController].any(
          (c) =>
              value(c) != null && (price(c)?.isFinite != true || price(c)! < 0),
        ) ||
        (minPrice != null && maxPrice != null && minPrice > maxPrice)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.minimumPriceError)));
      return;
    }
    context.goBack(
      ListingFilter(
        categoryId: _selectedCategoryId,
        categoryName: _selectedCategoryName,
        subcategoryId: _selectedSubcategoryId,
        subcategoryName: _selectedSubcategory,
        cityId: _selectedCityId,
        cityName: _selectedCity,
        brand: value(_brand),
        model: value(_model),
        storage: value(_storage),
        color: value(_color),
        condition: _condition,
        minPrice: minPrice,
        maxPrice: maxPrice,
        sort: _selectedSort,
        sellerType: _selectedSellerType,
      ),
    );
  }

  @override
  void dispose() {
    _brand.dispose();
    _model.dispose();
    _color.dispose();
    _storage.dispose();
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                children: [
                  12.height,
                  _buildSectionTitle(context.l10n.category),
                  10.height,
                  _buildCategoryRow(),
                  20.height,
                  _buildSectionTitle(context.l10n.price),
                  10.height,
                  _buildPriceRow(),
                  12.height,
                  _buildCityRow(),
                  16.height,
                  _buildSectionTitle(context.l10n.productCondition),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final c in ProductCondition.values)
                        if (c != ProductCondition.unknown)
                          ChoiceChip(
                            label: Text(conditionName(context, c)),
                            selected: _condition == c,
                            onSelected: (v) =>
                                setState(() => _condition = v ? c : null),
                          ),
                    ],
                  ),
                  for (final pair in [
                    (_brand, context.l10n.productBrand),
                    (_model, context.l10n.productModel),
                    (_color, context.l10n.productColor),
                    (_storage, context.l10n.productMemory),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: TextField(
                        controller: pair.$1,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: pair.$2,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  20.height,
                  _buildSectionTitle(context.l10n.sellerType),
                  10.height,
                  ...sellerTypeFilterOptions.map(_buildSellerTypeTile),
                  20.height,
                  _buildSectionTitle(context.l10n.sort),
                  10.height,
                  ...SortOption.values.map(_buildSortTile),
                  24.height,
                ],
              ),
            ),
            _buildApplyButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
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
          Expanded(
            child: Text(
              context.l10n.filters,
              textAlign: TextAlign.center,
              style: AppTextStyle.primaryText.copyWith(
                color: Colors.white,
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          InkWell(
            onTap: _resetFilters,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
              child: Text(
                context.l10n.reset,
                style: AppTextStyle.primaryText.copyWith(
                  color: AppColor.activeColor,
                  fontSize: 14.sp,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTextStyle.primaryText.copyWith(
        color: Colors.white,
        fontSize: 14.sp,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildCategoryRow() {
    return InkWell(
      borderRadius: BorderRadius.circular(12.r),
      onTap: () async {
        final result = await context.goTo<Map<String, String>>(
          const CategoryPickerPage(),
        );
        if (result != null && mounted) {
          setState(() {
            _selectedCategoryId = result['categoryId'];
            _selectedCategoryName = result['categoryName'];
            _selectedSubcategoryId = result['id'];
            _selectedSubcategory = result['name'];
          });
        }
      },
      child: Container(
        height: 48.h,
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        decoration: BoxDecoration(
          color: AppColor.bgSurfaceColor,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          children: [
            Icon(
              Icons.grid_view_rounded,
              color: AppColor.activeColor,
              size: 18.sp,
            ),
            10.width,
            Expanded(
              child: Text(
                _selectedSubcategory ??
                    _selectedCategoryName ??
                    context.l10n.category,
                style: AppTextStyle.primaryText.copyWith(
                  color: Colors.white,
                  fontSize: 14.sp,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: AppColor.tertiaryTextColor,
              size: 20.sp,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow() {
    return Row(
      children: [
        Expanded(
          child: _buildPriceField(_minController, context.l10n.minimumPrice),
        ),
        10.width,
        Expanded(
          child: _buildPriceField(_maxController, context.l10n.maximumPrice),
        ),
      ],
    );
  }

  Widget _buildPriceField(TextEditingController controller, String hint) {
    return SizedBox(
      height: 48.h,
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: AppTextStyle.primaryText.copyWith(
          color: Colors.white,
          fontSize: 14.sp,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppTextStyle.primaryText.copyWith(
            color: AppColor.tertiaryTextColor,
            fontSize: 14.sp,
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: 14.w),
          filled: true,
          fillColor: AppColor.bgSurfaceColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildCityRow() {
    return InkWell(
      borderRadius: BorderRadius.circular(12.r),
      onTap: _pickCity,
      child: Container(
        height: 48.h,
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        decoration: BoxDecoration(
          color: AppColor.bgSurfaceColor,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _selectedCity ?? context.l10n.searchCity,
                style: AppTextStyle.primaryText.copyWith(
                  color: _selectedCity == null
                      ? AppColor.tertiaryTextColor
                      : Colors.white,
                  fontSize: 14.sp,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: AppColor.tertiaryTextColor,
              size: 20.sp,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortTile(SortOption option) {
    final isSelected = _selectedSort == option;

    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: InkWell(
        borderRadius: BorderRadius.circular(12.r),
        onTap: () => setState(() => _selectedSort = option),
        child: Container(
          height: 48.h,
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          decoration: BoxDecoration(
            color: AppColor.bgSurfaceColor,
            borderRadius: BorderRadius.circular(12.r),
            border: isSelected
                ? Border.all(color: AppColor.activeColor, width: 1.w)
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  switch (option) {
                    SortOption.recommended => context.l10n.sortRecommended,
                    SortOption.lowestPrice => context.l10n.sortLowestPrice,
                    SortOption.highestPrice => context.l10n.sortHighestPrice,
                    SortOption.newest => context.l10n.sortNewestListings,
                  },
                  style: AppTextStyle.primaryText.copyWith(
                    color: isSelected ? AppColor.activeColor : Colors.white,
                    fontSize: 14.sp,
                  ),
                ),
              ),
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: isSelected
                    ? AppColor.activeColor
                    : AppColor.tertiaryTextColor,
                size: 20.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSellerTypeTile(SellerType type) {
    final selected = _selectedSellerType == type;
    return InkWell(
      onTap: () => setState(() {
        _selectedSellerType = selected ? null : type;
      }),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppColor.activeColor : Colors.grey.shade500,
            ),
            10.width,
            Text(
              sellerTypeFilterLabel(
                type,
                context.l10n,
                apiLabels: _sellerTypeLabels,
                languageCode: Localizations.localeOf(context).languageCode,
              ),
              style: AppTextStyle.primaryText.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApplyButton() {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
      child: SizedBox(
        width: double.infinity,
        height: 50.h,
        child: ElevatedButton(
          onPressed: _applyFilters,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColor.activeColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25.r),
            ),
            elevation: 0,
          ),
          child: Text(
            context.l10n.showListings,
            style: AppTextStyle.primaryText.copyWith(
              color: AppColor.primaryColor,
              fontSize: 15.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
