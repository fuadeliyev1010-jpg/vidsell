import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/widgets/turkey_city_picker.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:vidsell/core/utils/phone_validator.dart';
import 'package:vidsell/core/widgets/app_button.dart';
import 'package:vidsell/features/discover/models/store_draft.dart';
import 'package:vidsell/features/discover/models/city.dart';
import 'package:vidsell/features/discover/pages/store_location_picker_page.dart';
import 'package:vidsell/features/discover/services/store_location_geocoder.dart';
import 'package:vidsell/models/store/my_store.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';

class _PhoneEntry {
  _PhoneEntry({this.country = PhoneCountry.azerbaijan, String text = ''})
    : controller = TextEditingController(text: text);

  PhoneCountry country;
  final TextEditingController controller;
}

class BusinessContactPage extends StatefulWidget {
  const BusinessContactPage({super.key, required this.draft});

  final StoreDraft draft;

  @override
  State<BusinessContactPage> createState() => _BusinessContactPageState();
}

class _BusinessContactPageState extends State<BusinessContactPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _shortNumberController = TextEditingController();
  late final _PhoneEntry _mainPhone;
  final List<_PhoneEntry> _additionalPhones = [];
  bool _isSubmitting = false;
  String? _emailError;
  String? _phoneError;
  double? _latitude;
  double? _longitude;

  final List<TextInputFormatter> _phoneFormatters = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(15),
  ];

  @override
  void initState() {
    super.initState();
    _mainPhone = _entryFromNumber(
      widget.draft.mainPhone.isNotEmpty
          ? widget.draft.mainPhone
          : widget.draft.phoneNumber,
    );
    _emailController.text = widget.draft.email;
    _cityController.text = widget.draft.city;
    _addressController.text = widget.draft.address;
    _shortNumberController.text = widget.draft.shortNumber;
    _latitude = widget.draft.latitude;
    _longitude = widget.draft.longitude;
    for (final phone in widget.draft.additionalPhones) {
      final entry = _entryFromNumber(phone);
      _additionalPhones.add(entry);
      entry.controller.addListener(_persistLocalDraft);
    }
    _emailController.addListener(_persistLocalDraft);
    _cityController.addListener(_persistLocalDraft);
    _addressController.addListener(_persistLocalDraft);
    _shortNumberController.addListener(_persistLocalDraft);
    _mainPhone.controller.addListener(_persistLocalDraft);
  }

  /// Splits "+994501234567" into country + national number.
  _PhoneEntry _entryFromNumber(String number) {
    for (final country in PhoneCountry.values) {
      final national = PhoneValidator.national(country, number);
      if (national != null) {
        return _PhoneEntry(country: country, text: national);
      }
    }
    return _PhoneEntry();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _shortNumberController.dispose();
    _mainPhone.controller.dispose();
    for (final entry in _additionalPhones) {
      entry.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(72.h),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              SizedBox(
                height: 64.h,
                child: Row(
                  children: [
                    IconButton(
                      onPressed: context.goBack,
                      icon: Icon(
                        Icons.arrow_back_ios_new,
                        color: AppColor.tertiaryTextColor,
                        size: 24.sp,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      context.l10n.stepOfThree('3'),
                      style: AppTextStyle.primaryText.copyWith(fontSize: 16.sp),
                    ),
                    16.width,
                  ],
                ),
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColor.bgSecondary,
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 24.h),
          child: _buildContactCard(),
        ),
      ),
      bottomNavigationBar: _buildBottomActions(),
    );
  }

  Widget _buildContactCard() {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColor.bgSecondary,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.businessContact,
            style: AppTextStyle.primaryText.copyWith(fontSize: 16.sp),
          ),
          14.height,
          _FloatingField(
            controller: _cityController,
            label: context.l10n.searchCity,
            readOnly: true,
            onTap: _selectCity,
          ),
          14.height,
          _FloatingField(
            controller: _addressController,
            label: context.l10n.businessEditAddress,
            readOnly: true,
            onTap: _selectAddressFromMap,
            trailing: IconButton(
              tooltip: context.l10n.mapChooseAddress,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: BoxConstraints.tightFor(width: 32.w, height: 32.h),
              onPressed: _selectAddressFromMap,
              icon: const Icon(
                Icons.map_outlined,
                color: AppColor.tertiaryTextColor,
              ),
            ),
          ),
          14.height,
          _FloatingField(
            controller: _emailController,
            label: context.l10n.email,
            keyboardType: TextInputType.emailAddress,
            isRequired: true,
          ),
          if (_emailError case final error?) ...[4.height, _inlineError(error)],
          14.height,
          Row(
            children: [
              Expanded(child: _buildPhoneField(_mainPhone)),
              8.width,
              SizedBox(
                width: 106.w,
                height: 45.h,
                child: AppButton(
                  text: context.l10n.addContact,
                  height: 45.h,
                  color: AppColor.bgElavated,
                  textColor: Colors.white,
                  onPressed: _addPhone,
                ),
              ),
            ],
          ),
          14.height,
          for (final entry in _additionalPhones)
            Padding(
              key: ObjectKey(entry),
              padding: EdgeInsets.only(bottom: 14.h),
              child: Row(
                children: [
                  Expanded(child: _buildPhoneField(entry)),
                  8.width,
                  SizedBox(
                    width: 106.w,
                    height: 45.h,
                    child: AppButton(
                      text: context.l10n.delete,
                      height: 45.h,
                      color: const Color(0xff32161B),
                      textColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      onPressed: () => _removePhone(entry),
                    ),
                  ),
                ],
              ),
            ),
          if (_phoneError case final error?) ...[4.height, _inlineError(error)],
          _FloatingField(
            controller: _shortNumberController,
            label: context.l10n.shortNumber,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneField(_PhoneEntry entry) {
    return _FloatingField(
      controller: entry.controller,
      label: context.l10n.phone,
      keyboardType: TextInputType.phone,
      inputFormatters: _phoneFormatters,
      country: entry.country,
      onCountryChanged: (country) => setState(() => entry.country = country),
    );
  }

  Widget _inlineError(String message) => Padding(
    padding: EdgeInsets.only(left: 4.w),
    child: Text(
      message,
      style: TextStyle(color: Colors.redAccent, fontSize: 12.sp),
    ),
  );

  Widget _buildBottomActions() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 8.h),
        child: Row(
          children: [
            Expanded(
              child: AppButton(
                text: context.l10n.clear,
                color: AppColor.bgElavated,
                height: 48.h,
                onPressed: _clearForm,
              ),
            ),
            8.width,
            Expanded(
              child: AppButton(
                text: context.l10n.send,
                height: 48.h,
                isLoading: _isSubmitting,
                onPressed: _submitApplication,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addPhone() {
    final entry = _PhoneEntry();
    entry.controller.addListener(_persistLocalDraft);
    setState(() => _additionalPhones.add(entry));
    _persistLocalDraft();
  }

  void _removePhone(_PhoneEntry entry) {
    entry.controller.removeListener(_persistLocalDraft);
    setState(() => _additionalPhones.remove(entry));
    _persistLocalDraft();
    // Dispose after the field has left the tree.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => entry.controller.dispose(),
    );
  }

  void _clearForm() {
    final removed = List<_PhoneEntry>.of(_additionalPhones);
    for (final entry in removed) {
      entry.controller.removeListener(_persistLocalDraft);
    }
    setState(() {
      _emailController.clear();
      _cityController.clear();
      _addressController.clear();
      _latitude = null;
      _longitude = null;
      _shortNumberController.clear();
      _mainPhone.controller.clear();
      _mainPhone.country = PhoneCountry.azerbaijan;
      _additionalPhones.clear();
    });
    _persistLocalDraft();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final entry in removed) {
        entry.controller.dispose();
      }
    });
  }

  String? _normalized(_PhoneEntry entry) =>
      PhoneValidator.normalize(entry.country, entry.controller.text);

  bool _isValidEmail(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim());

  String _draftPhone(_PhoneEntry entry) {
    final value = entry.controller.text.trim();
    if (value.isEmpty) return '';
    return _normalized(entry) ?? '${entry.country.dialCode}$value';
  }

  Future<void> _selectCity() async {
    final city = await showTurkeyCityPicker(
      context,
      selectedCity: _cityController.text,
    );
    if (city == null || !mounted) return;
    if (city.name != _cityController.text) {
      _latitude = null;
      _longitude = null;
      _addressController.clear();
    }
    _cityController.text = city.name;
    _persistLocalDraft();
  }

  Future<void> _selectAddressFromMap() async {
    final city = TurkishCityCatalog.find(_cityController.text);
    if (city == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.mapSelectCityFirst)));
      return;
    }
    final location = await context.goTo<StoreLocationAddress>(
      StoreLocationPickerPage(
        city: city,
        initialPoint: _latitude != null && _longitude != null
            ? LatLng(_latitude!, _longitude!)
            : null,
      ),
      fullscreenDialog: true,
    );
    if (location == null || !mounted) return;
    _latitude = location.latitude;
    _longitude = location.longitude;
    _addressController.text = location.address;
    _persistLocalDraft();
  }

  void _persistLocalDraft() {
    if (!mounted) return;
    context.read<BusinessRepository>().saveDraft(
      widget.draft.copyWith(
        email: _emailController.text,
        city: _cityController.text,
        address: _addressController.text,
        latitude: _latitude,
        longitude: _longitude,
        clearLocation: _latitude == null || _longitude == null,
        mainPhone: _draftPhone(_mainPhone),
        additionalPhones: _additionalPhones
            .map(_draftPhone)
            .where((phone) => phone.trim().isNotEmpty)
            .toList(growable: false),
        shortNumber: _shortNumberController.text,
      ),
    );
  }

  Future<void> _submitApplication() async {
    void showMessage(String text) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }

    if (_isSubmitting) return;
    final entries = [_mainPhone, ..._additionalPhones];
    final hasInvalidPhone = entries.any(
      (entry) =>
          entry.controller.text.trim().isNotEmpty && _normalized(entry) == null,
    );
    final hasPhone = entries.any((entry) => _normalized(entry) != null);
    final hasValidEmail = _isValidEmail(_emailController.text);
    setState(() {
      _emailError = hasValidEmail ? null : context.l10n.invalidEmailAddress;
      _phoneError = hasPhone && !hasInvalidPhone
          ? null
          : context.l10n.invalidContactPhone;
    });
    if (!hasValidEmail || !hasPhone || hasInvalidPhone) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final requestDraft = widget.draft.copyWith(
        email: _emailController.text,
        city: _cityController.text.trim(),
        address: _addressController.text.trim(),
        latitude: _latitude,
        longitude: _longitude,
        clearLocation: _latitude == null || _longitude == null,
        mainPhone: _normalized(_mainPhone) ?? '',
        additionalPhones: entries
            .skip(1)
            .map(_normalized)
            .whereType<String>()
            .toList(growable: false),
        shortNumber: _shortNumberController.text,
      );
      final store = await context
          .read<BusinessRepository>()
          .createStoreApplication(requestDraft);
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.55),
        builder: (context) => _ApplicationAcceptedSheet(store: store),
      );
      if (mounted) context.goBack(store);
    } on StoreApplicationDetailsUpdateException catch (error) {
      await _handleDetailsUpdateFailure(error);
    } on ArgumentError catch (error, stackTrace) {
      _logSubmissionFailure(error, stackTrace);
      if (mounted) showMessage(context.l10n.fillRequiredFields);
    } catch (error, stackTrace) {
      _logSubmissionFailure(error, stackTrace);
      if (mounted) {
        showMessage(
          error is ApiException
              ? _localizedStoreError(error)
              : context.l10n.genericError,
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _localizedStoreError(ApiException error) => switch (error.statusCode) {
    400 => context.l10n.storeApplicationValidationFailed,
    409 => context.l10n.storeApplicationAlreadyExists,
    _ => context.l10n.localizedApiError(error),
  };

  Future<void> _handleDetailsUpdateFailure(
    StoreApplicationDetailsUpdateException error,
  ) async {
    final status = error.store.status.isEmpty
        ? 'APPLICATION'
        : error.store.status;
    final shouldRetry = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.storeApplicationDetailsNotSaved),
        content: Text(
          context.l10n.storeApplicationPartialFailure(
            status,
            '${error.cause.statusCode ?? 'unknown'}',
            error.cause.code ?? 'unknown',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.later),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.retry),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (shouldRetry != true) {
      context.goBack(error.store);
      return;
    }

    try {
      final repository = context.read<BusinessRepository>();
      final store = await repository.createStoreApplication(
        repository.currentDraft ?? widget.draft,
      );
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.55),
        builder: (context) => _ApplicationAcceptedSheet(store: store),
      );
      if (mounted) context.goBack(store);
    } on StoreApplicationDetailsUpdateException catch (retryError) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.storeApplicationPartialFailure(
              retryError.store.status.isEmpty
                  ? 'APPLICATION'
                  : retryError.store.status,
              '${retryError.cause.statusCode ?? 'unknown'}',
              retryError.cause.code ?? 'unknown',
            ),
          ),
        ),
      );
      context.goBack(retryError.store);
    } on ApiException catch (retryError) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_localizedStoreError(retryError))));
      context.goBack(error.store);
    }
  }

  void _logSubmissionFailure(Object error, StackTrace stackTrace) {
    if (!kDebugMode) return;
    debugPrint('[StoreApplication] Submission failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

/// Same behaviour as the first page: 45 high when empty and unfocused,
/// a bit higher (small label on top, input below) when focused or filled.
/// If [country] is set, a flag dropdown + dial code appear while active.
class _FloatingField extends StatefulWidget {
  const _FloatingField({
    required this.controller,
    required this.label,
    this.keyboardType,
    this.inputFormatters,
    this.isRequired = false,
    this.country,
    this.onCountryChanged,
    this.readOnly = false,
    this.onTap,
    this.trailing,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool isRequired;
  final PhoneCountry? country;
  final ValueChanged<PhoneCountry>? onCountryChanged;
  final bool readOnly;
  final VoidCallback? onTap;
  final Widget? trailing;

  static double get normalHeight => 45.h;
  static double get activeHeight => 63.h;
  static double get activePhoneHeight => 88.h;

  @override
  State<_FloatingField> createState() => _FloatingFieldState();
}

class _FloatingFieldState extends State<_FloatingField> {
  final FocusNode _focusNode = FocusNode();
  bool _menuOpen = false;

  // _menuOpen keeps the field expanded while the country menu steals focus.
  bool get _isActive =>
      _focusNode.hasFocus || widget.controller.text.isNotEmpty || _menuOpen;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_refresh);
    widget.controller.addListener(_refresh);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_refresh);
    widget.controller.removeListener(_refresh);
    _focusNode.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Widget _buildCountrySelector(PhoneCountry country) {
    return PopupMenuButton<PhoneCountry>(
      tooltip: '',
      padding: EdgeInsets.zero,
      color: AppColor.bgSurfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
      onOpened: () => setState(() => _menuOpen = true),
      onCanceled: () {
        setState(() => _menuOpen = false);
        _focusNode.requestFocus();
      },
      onSelected: (value) {
        setState(() => _menuOpen = false);
        widget.onCountryChanged?.call(value);
        _focusNode.requestFocus();
      },
      itemBuilder: (context) => PhoneCountry.values
          .map(
            (c) => PopupMenuItem<PhoneCountry>(
              value: c,
              child: Row(
                children: [
                  Text(c.flag, style: TextStyle(fontSize: 18.sp)),
                  8.width,
                  Text(
                    c == PhoneCountry.azerbaijan
                        ? context.l10n.regionAzerbaijan
                        : context.l10n.regionTurkey,
                    style: AppTextStyle.primaryText.copyWith(fontSize: 12.sp),
                  ),
                  8.width,
                  Text(
                    c.dialCode,
                    style: AppTextStyle.mutedText.copyWith(fontSize: 10.sp),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(country.flag, style: TextStyle(fontSize: 18.sp)),
          2.width,
          Icon(
            Icons.keyboard_arrow_down,
            color: AppColor.tertiaryTextColor,
            size: 18.sp,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _isActive;
    final country = widget.country;
    final isPhone = country != null;
    final input = TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      readOnly: widget.readOnly,
      maxLines: 1,
      style: AppTextStyle.primaryText.copyWith(
        color: Colors.white,
        fontSize: 14.sp,
      ),
      decoration: InputDecoration(
        isDense: true,
        filled: false,
        contentPadding: EdgeInsets.zero,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        prefixText: isPhone && active ? '${country.dialCode} ' : null,
        prefixStyle: AppTextStyle.primaryText.copyWith(
          color: Colors.white,
          fontSize: 14.sp,
        ),
        hint: isPhone && active
            ? Text(
                country.hint,
                style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
              )
            : active
            ? Text.rich(
                TextSpan(
                  text: widget.label,
                  style: AppTextStyle.mutedText.copyWith(fontSize: 11.sp),
                  children: [
                    if (widget.isRequired)
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(color: Colors.red),
                      ),
                  ],
                ),
              )
            : Text.rich(
                TextSpan(
                  text: widget.label,
                  style: AppTextStyle.mutedText.copyWith(fontSize: 12.sp),
                  children: [
                    if (widget.isRequired)
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(color: Colors.red),
                      ),
                  ],
                ),
              ),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap ?? () => _focusNode.requestFocus(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        height: active
            ? isPhone
                  ? _FloatingField.activePhoneHeight
                  : _FloatingField.activeHeight
            : _FloatingField.normalHeight,
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        decoration: BoxDecoration(
          color: AppColor.bgElavated,
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (active) ...[
              Text.rich(
                TextSpan(
                  text: widget.label,
                  style: AppTextStyle.mutedText.copyWith(fontSize: 11.sp),
                ),
              ),
              2.height,
            ],
            if (isPhone && active)
              Row(
                children: [
                  _buildCountrySelector(country),
                  8.width,
                  Expanded(child: input),
                ],
              )
            else
              Row(
                children: [
                  Expanded(child: input),
                  ?widget.trailing,
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ApplicationAcceptedSheet extends StatelessWidget {
  const _ApplicationAcceptedSheet({required this.store});

  final MyStore store;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 32.h),
        decoration: BoxDecoration(
          color: AppColor.bgSecondary,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 18.w,
              height: 18.w,
              decoration: BoxDecoration(
                color: AppColor.success,
                borderRadius: BorderRadius.circular(3.r),
              ),
              child: Icon(
                Icons.check,
                color: AppColor.primaryColor,
                size: 14.sp,
              ),
            ),
            18.height,
            Text(
              context.l10n.applicationAccepted,
              textAlign: TextAlign.center,
              style: AppTextStyle.primaryText.copyWith(
                fontSize: 16.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
            16.height,
            Text(
              AppLocalizations.of(context)!.applicationReviewMessage,
              textAlign: TextAlign.center,
              style: AppTextStyle.mutedText.copyWith(
                fontSize: 14.sp,
                height: 1.4,
              ),
            ),
            8.height,
            Text(
              AppLocalizations.of(context)!.applicationIdLabel(store.id),
              style: AppTextStyle.mutedText.copyWith(fontSize: 11.sp),
            ),
            18.height,
            SizedBox(
              width: double.infinity,
              child: AppButton(
                text: 'Aydındır',
                height: 48.h,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
