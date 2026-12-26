import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/config/feature_flags.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/data/turkey_cities.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/core/widgets/turkey_city_picker.dart';
import 'package:vidsell/features/discover/models/category_item.dart';
import 'package:vidsell/features/discover/models/city.dart';
import 'package:vidsell/features/discover/models/subcategory.dart';
import 'package:vidsell/features/discover/repositories/city_repository.dart';
import 'package:vidsell/features/new_listing/models/listing_draft.dart';
import 'package:vidsell/features/new_listing/repositories/listing_repository.dart';
import 'package:vidsell/features/new_listing/pages/listing_submission_success_page.dart';
import 'package:vidsell/features/new_listing/widgets/listing_basic_info_section.dart';
import 'package:vidsell/features/new_listing/widgets/listing_contact_section.dart';
import 'package:vidsell/features/new_listing/widgets/listing_media_section.dart';
import 'package:vidsell/features/new_listing/widgets/listing_price_section.dart';
import 'package:vidsell/features/new_listing/widgets/listing_form_components.dart';

import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:vidsell/models/product/product.dart';
export 'package:vidsell/features/new_listing/models/listing_draft.dart';

class NewListingFormPage extends StatefulWidget {
  const NewListingFormPage({
    super.key,
    required this.category,
    this.subcategory,
    required this.title,
    this.repository,
    this.cityRepository,
  });

  final CategoryItem category;
  final Subcategory? subcategory;
  final String title;
  final ListingRepository? repository;
  final CityRepository? cityRepository;

  @override
  State<NewListingFormPage> createState() => _NewListingFormPageState();
}

class _NewListingFormPageState extends State<NewListingFormPage> {
  late final ListingRepository _listingRepository;
  late final CityRepository _cityRepository;
  late final bool _isMockBackend;
  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  ListingCondition? _condition;
  DeliveryOption? _delivery;
  ContactMethod _contactMethod = ContactMethod.callsAndMessages;
  SellerType _sellerType = SellerType.individual;
  bool _isSubmitting = false;
  bool _coverBusy = false;
  ProductVideoAttachmentException? _pendingVideo;
  String? _priceError;
  final List<String> _videoUrls = [];
  final List<Duration> _videoDurations = [];
  final List<String> _videoCoverUrls = [];
  final List<String> _imageUrls = [];

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _priceController.dispose();
    _titleController.dispose();
    _cityController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _isMockBackend = context.read<AppConfig>().useMockBackend;
    _listingRepository = widget.repository ?? context.read<ListingRepository>();
    _cityRepository = widget.cityRepository ?? context.read<CityRepository>();
  }

  void _resetForm() {
    setState(() {
      _brandController.clear();
      _modelController.clear();
      _priceController.clear();
      _titleController.clear();
      _cityController.clear();
      _priceError = null;
      _nameController.clear();
      _emailController.clear();
      _phoneController.clear();
      _descriptionController.clear();
      _condition = null;
      _delivery = null;
      _contactMethod = ContactMethod.callsAndMessages;
      _sellerType = SellerType.individual;
      _videoUrls.clear();
      _coverBusy = false;
      _videoDurations.clear();
      _videoCoverUrls.clear();
      _imageUrls.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pending = _pendingVideo;
    if (pending != null) {
      return Scaffold(
        backgroundColor: AppColor.primaryColor,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(pending.product.title, style: AppTextStyle.primaryText),
                  16.height,
                  Text(
                    context.l10n.listingCreatedVideoFailed,
                    textAlign: TextAlign.center,
                    style: AppTextStyle.primaryText,
                  ),
                  16.height,
                  if (_isSubmitting)
                    const CircularProgressIndicator()
                  else ...[
                    FilledButton(
                      onPressed: () => _retryVideo(pending),
                      child: Text(context.l10n.retry),
                    ),
                    TextButton(
                      onPressed: () => context.goBack(),
                      child: Text(context.l10n.close),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildAppBar(widget.title),
            14.height,
            const Divider(color: AppColor.bgSecondary, thickness: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    16.height,
                    _buildCategoryField(),
                    if (_isMockBackend) ...[
                      12.height,
                      ListingSectionHeader(context.l10n.sellerType),
                      ListingRadioRow(
                        label: context.l10n.individual,
                        selected: _sellerType == SellerType.individual,
                        onTap: () =>
                            setState(() => _sellerType = SellerType.individual),
                      ),
                      ListingRadioRow(
                        label: context.l10n.store,
                        selected: _sellerType == SellerType.store,
                        onTap: () =>
                            setState(() => _sellerType = SellerType.store),
                      ),
                    ],
                    12.height,
                    if (_showsBrandAndModel)
                      ListingBasicInfoSection(
                        brandController: _brandController,
                        modelController: _modelController,
                      ),
                    12.height,
                    ListingPriceSection(
                      priceController: _priceController,
                      errorText: _priceError,
                      onChanged: () {
                        if (_priceError != null) {
                          setState(() => _priceError = null);
                        }
                      },
                    ),
                    12.height,
                    _buildCityField(),
                    24.height,
                    ListingSectionHeader(context.l10n.listingCondition),
                    ListingRadioRow(
                      label: context.l10n.newCondition,
                      selected: _condition == ListingCondition.newItem,
                      onTap: () =>
                          setState(() => _condition = ListingCondition.newItem),
                    ),
                    ListingRadioRow(
                      label: context.l10n.usedCondition,
                      selected: _condition == ListingCondition.used,
                      onTap: () =>
                          setState(() => _condition = ListingCondition.used),
                    ),
                    if (_isMockBackend) ...[
                      24.height,
                      ListingSectionHeader(context.l10n.listingDelivery),
                      ListingRadioRow(
                        label: context.l10n.freeDelivery,
                        selected: _delivery == DeliveryOption.free,
                        onTap: () =>
                            setState(() => _delivery = DeliveryOption.free),
                      ),
                      ListingRadioRow(
                        label: context.l10n.deliveryToRegions,
                        selected: _delivery == DeliveryOption.paid,
                        onTap: () =>
                            setState(() => _delivery = DeliveryOption.paid),
                      ),
                      ListingRadioRow(
                        label: context.l10n.pickupAtAddress,
                        selected: _delivery == DeliveryOption.none,
                        onTap: () =>
                            setState(() => _delivery = DeliveryOption.none),
                      ),
                    ],
                    24.height,
                    ListingTextField(
                      controller: _titleController,
                      label: context.l10n.listingTitle,
                    ),
                    24.height,
                    ListingSectionHeader(context.l10n.listingContent),
                    12.height,
                    _buildDescriptionField(),
                    if (_isMockBackend) ...[
                      24.height,
                      ListingContactSection(
                        nameController: _nameController,
                        emailController: _emailController,
                        phoneController: _phoneController,
                        contactMethod: _contactMethod,
                        onContactMethodChanged: (method) =>
                            setState(() => _contactMethod = method),
                      ),
                    ],
                    24.height,
                    AbsorbPointer(
                      absorbing: _isSubmitting,
                      child: ListingMediaSection(
                        onCoverBusy: (busy) {
                          if (_coverBusy != busy) {
                            setState(() => _coverBusy = busy);
                          }
                        },
                        imagePaths: _imageUrls,
                        videoPaths: _videoUrls,
                        videoDurations: _videoDurations,
                        onImageAdded: (path) =>
                            setState(() => _imageUrls.add(path)),
                        onImageRemoved: (index) =>
                            setState(() => _imageUrls.removeAt(index)),
                        onVideoAdded: (path, duration) => setState(() {
                          _coverBusy = true;
                          _videoUrls.add(path);
                          _videoDurations.add(duration);
                          _videoCoverUrls.add('');
                        }),
                        onVideoRemoved: (index) => setState(() {
                          _coverBusy = false;
                          final coverPath = _videoCoverUrls[index];
                          if (coverPath.isNotEmpty) {
                            _imageUrls.remove(coverPath);
                          }
                          _videoUrls.removeAt(index);
                          _videoDurations.removeAt(index);
                          _videoCoverUrls.removeAt(index);
                        }),
                        onVideoCoverChanged: (index, path) {
                          if (index >= _videoCoverUrls.length) return;
                          setState(() {
                            final previousPath = _videoCoverUrls[index];
                            _videoCoverUrls[index] = path;
                            if (previousPath.isEmpty) {
                              _imageUrls.add(path);
                            } else {
                              final imageIndex = _imageUrls.indexOf(
                                previousPath,
                              );
                              if (imageIndex >= 0) {
                                _imageUrls[imageIndex] = path;
                              }
                            }
                          });
                        },
                      ),
                    ),
                    24.height,
                    _buildFinishButton(),
                    12.height,
                    Text(
                      AppLocalizations.of(context)!.listingRulesText,
                      style: AppTextStyle.mutedText.copyWith(
                        fontSize: 11.sp,
                        color: AppColor.tertiaryTextColor,
                      ),
                    ),
                    24.height,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(String title) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Row(
        children: [
          IconButton(
            onPressed: context.goBack,
            icon: Icon(
              Icons.arrow_back_ios,
              color: AppColor.tertiaryTextColor,
              size: 24.sp,
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyle.primaryText.copyWith(
                color: Colors.white,
                fontSize: 18.sp,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          SizedBox(
            width: 80.w,
            child: TextButton(
              onPressed: _resetForm,
              child: Text(
                context.l10n.reset,
                textAlign: TextAlign.right,
                style: AppTextStyle.primaryText.copyWith(
                  color: AppColor.activeColor,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryField() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: listingFieldDecoration,
      child: Row(
        children: [
          Container(
            width: 32.w,
            height: 32.w,
            decoration: BoxDecoration(
              color: AppColor.primaryColor,
              borderRadius: BorderRadius.circular(6.r),
            ),
            padding: EdgeInsets.all(5.w),
            child: widget.category.iconPath.endsWith('.svg')
                ? SvgPicture.asset(
                    widget.category.iconPath,
                    fit: BoxFit.contain,
                  )
                : Image.asset(widget.category.iconPath, fit: BoxFit.contain),
          ),
          12.width,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.category,
                  style: AppTextStyle.mutedText.copyWith(fontSize: 11.sp),
                ),
                2.height,
                Text(
                  widget.subcategory == null
                      ? widget.category.localizedLabel(context.l10n)
                      : '${widget.category.localizedLabel(context.l10n)}/'
                            '${widget.subcategory!.localizedLabel(context.l10n)}',
                  style: AppTextStyle.primaryText.copyWith(
                    color: Colors.white,
                    fontSize: 14.sp,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: context.goBack,
            icon: Icon(
              Icons.close,
              color: AppColor.tertiaryTextColor,
              size: 18.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCityField() {
    return InkWell(
      borderRadius: BorderRadius.circular(12.r),
      onTap: _selectCity,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: listingFieldDecoration,
        child: Row(
          children: [
            Expanded(
              child: Text(
                _cityController.text.isEmpty
                    ? context.l10n.searchCity
                    : _cityController.text,
                style: AppTextStyle.primaryText.copyWith(
                  color: _cityController.text.isEmpty
                      ? AppColor.tertiaryTextColor
                      : Colors.white,
                  fontSize: 14.sp,
                ),
              ),
            ),
            if (_cityController.text.isNotEmpty)
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => setState(() => _cityController.clear()),
                icon: Icon(
                  Icons.close,
                  color: AppColor.tertiaryTextColor,
                  size: 18.sp,
                ),
              )
            else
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

  bool get _showsBrandAndModel =>
      widget.category.id == 'electronics' ||
      widget.category.id == 'vehicles' ||
      widget.category.id == 'home-appliances';

  Future<void> _selectCity() async {
    final selected = await showTurkeyCityPicker(
      context,
      selectedCity: _cityController.text,
    );
    if (selected != null && mounted) {
      setState(() => _cityController.text = selected.name);
    }
  }

  Widget _buildDescriptionField() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      decoration: listingFieldDecoration,
      child: TextField(
        controller: _descriptionController,
        minLines: 4,
        maxLines: 4,
        style: AppTextStyle.primaryText.copyWith(
          color: Colors.white,
          fontSize: 14.sp,
        ),
        decoration: listingInputDecoration(
          hint: context.l10n.listingDescriptionHint,
        ),
      ),
    );
  }

  Widget _buildFinishButton() {
    return SizedBox(
      width: double.infinity,
      height: 48.h,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColor.activeColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
        onPressed: _isSubmitting || _coverBusy ? null : _submitListing,
        child: Text(
          _isSubmitting
              ? AppLocalizations.of(context)!.submitting
              : AppLocalizations.of(context)!.createListing,
          style: AppTextStyle.primaryText.copyWith(
            color: Colors.white,
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Future<void> _retryVideo(ProductVideoAttachmentException pending) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final product = await pending.retry();
      if (mounted) await _finishListing(product);
    } on ProductVideoAttachmentException catch (error) {
      if (mounted) setState(() => _pendingVideo = error);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _submitListing() async {
    if (_isSubmitting || _pendingVideo != null) return;
    final price = parseListingPrice(_priceController.text);
    final l10n = context.l10n;
    final invalidPrice = price == null || price <= 0;
    setState(() {
      _priceError = invalidPrice ? l10n.listingPriceMustBePositive : null;
    });
    final missing = <String>[
      if (_cityController.text.trim().isEmpty) l10n.listingFieldCity,
      if (_condition == null) l10n.listingFieldCondition,
      if (_titleController.text.trim().isEmpty) l10n.listingFieldTitle,
      if (_descriptionController.text.trim().isEmpty)
        l10n.listingFieldDescription,
      if (_isMockBackend && _delivery == null) l10n.listingFieldDelivery,
      if (_isMockBackend && _nameController.text.trim().isEmpty)
        l10n.listingFieldName,
      if (_isMockBackend && _emailController.text.trim().isEmpty)
        l10n.listingFieldEmail,
      if (_isMockBackend && _phoneController.text.trim().isEmpty)
        l10n.listingFieldPhone,
      if (_isMockBackend && _imageUrls.isEmpty && _videoUrls.isEmpty)
        l10n.listingFieldMedia,
    ];
    if (invalidPrice || missing.isNotEmpty) {
      if (missing.isEmpty) return;
      _showMessage(l10n.fillListingFields(missing.join(', ')));
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final selectedCity = _isMockBackend
          ? await _resolveCity(_cityController.text, l10n)
          : City(id: '', name: _cityController.text.trim());
      if (!mounted) return;
      if (selectedCity == null) {
        _showMessage(l10n.listingCityNotFound);
        return;
      }
      final draft = ListingDraft(
        categoryId: widget.category.id,
        categoryName: widget.category.localizedLabel(l10n),
        subcategoryId: widget.subcategory?.id ?? '',
        subcategoryName: widget.subcategory?.localizedLabel(l10n) ?? '',
        brand: _brandController.text.trim(),
        model: _modelController.text.trim(),
        price: price,
        city: selectedCity.name,
        cityId: selectedCity.id,
        condition: _condition!,
        delivery: _delivery,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        sellerName: _isMockBackend ? _nameController.text.trim() : '',
        email: _isMockBackend ? _emailController.text.trim() : '',
        phone: _isMockBackend ? _phoneController.text.trim() : '',
        contactMethod: _contactMethod.name,
        imagePaths: List.unmodifiable(_imageUrls),
        videoPaths: List.unmodifiable(_videoUrls),
        sellerType: _sellerType,
        videoCoverPaths: List.unmodifiable(_videoCoverUrls),
      );
      final product = await _listingRepository.createListing(draft);
      if (mounted) await _finishListing(product);
    } on ProductVideoAttachmentException catch (error) {
      if (mounted) setState(() => _pendingVideo = error);
    } catch (error) {
      if (mounted) {
        final message = error is StateError && error.message == 'missing_media'
            ? l10n.listingMediaRequired
            : l10n.genericError;
        _showMessage(message);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _finishListing(Product product) async {
    if (FeatureFlags.maybeOf(context)?.promotionsEnabled ?? false) {
      await context.goToListingPromotion(product: product);
    } else {
      context.goAndClear(
        ListingSubmissionSuccessPage(
          product: product,
          package: null,
          purchase: null,
          paidAmount: 0,
          currency: product.currency,
        ),
      );
    }
  }

  Future<City?> _resolveCity(String input, AppLocalizations l10n) async {
    final normalizedInput = _normalizeCityName(input);
    final cities = await _cityRepository.fetchCities();
    for (final city in cities) {
      if (_normalizeCityName(city.name) == normalizedInput ||
          _normalizeCityName(city.localizedName(l10n)) == normalizedInput) {
        return city;
      }
    }
    return null;
  }

  String _normalizeCityName(String value) => normalizeTurkishCity(value);

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
