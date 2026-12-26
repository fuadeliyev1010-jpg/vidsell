import 'package:vidsell/features/discover/models/category_item.dart';
import 'package:vidsell/models/store/my_store.dart';

class StoreDraft {
  const StoreDraft({
    required this.phoneNumber,
    this.storeName = '',
    this.storeTitle = '',
    this.slogan = '',
    this.description = '',
    this.categoryNames = const [],
    this.city = '',
    this.address = '',
    this.legalTitle = '',
    this.logoPath,
    this.bannerPath,
    this.alwaysOpen = false,
    this.openDays = const [],
    this.openingTime = '00:00',
    this.closingTime = '00:00',
    this.email = '',
    this.mainPhone = '',
    this.additionalPhones = const [],
    this.shortNumber = '',
    this.latitude,
    this.longitude,
  });

  final String phoneNumber;
  final String storeName;
  final String storeTitle;
  final String slogan;
  final String description;
  final List<String> categoryNames;
  final String city;
  final String address;
  final String legalTitle;
  final String? logoPath;
  final String? bannerPath;
  final bool alwaysOpen;
  final List<String> openDays;
  final String openingTime;
  final String closingTime;
  final String email;
  final String mainPhone;
  final List<String> additionalPhones;
  final String shortNumber;
  final double? latitude;
  final double? longitude;

  factory StoreDraft.fromStore({required MyStore store, StoreDraft? previous}) {
    final serverCategories = store.categories.isNotEmpty
        ? store.categories
        : previous?.categoryNames.isNotEmpty == true
        ? previous!.categoryNames
        : [if (store.category.trim().isNotEmpty) store.category];
    final serverPhones = store.phoneNumbers
        .map((phone) => phone.fullNumber)
        .toList(growable: false);
    final previousPhones = [
      if (previous?.mainPhone.trim().isNotEmpty == true) previous!.mainPhone,
      ...?previous?.additionalPhones,
    ];
    final phones = serverPhones.isNotEmpty
        ? serverPhones
        : previousPhones.isNotEmpty
        ? previousPhones
        : [
            if (store.phone.trim().isNotEmpty)
              store.phone
            else if (previous?.phoneNumber.trim().isNotEmpty == true)
              previous!.phoneNumber,
          ];
    final hours = store.workingHourEntries;
    final localHours = previous?.openDays ?? const <String>[];
    final categoryNames = serverCategories.isNotEmpty
        ? serverCategories.map(_categoryDisplayName).toList(growable: false)
        : previous?.categoryNames ?? const <String>[];

    return StoreDraft(
      phoneNumber: previous?.phoneNumber ?? store.phone,
      storeTitle: previous?.storeTitle ?? '',
      storeName: store.name.trim().isNotEmpty
          ? store.name
          : previous?.storeName ?? '',
      slogan: _serverValue(store.slogan) ?? previous?.slogan ?? '',
      description: store.description.trim().isNotEmpty
          ? store.description
          : previous?.description ?? '',
      categoryNames: categoryNames,
      city: _serverValue(store.city) ?? previous?.city ?? '',
      address: _serverValue(store.address) ?? previous?.address ?? '',
      legalTitle: _serverValue(store.legalTitle) ?? previous?.legalTitle ?? '',
      logoPath: store.logoUrl ?? previous?.logoPath,
      bannerPath: store.bannerUrl ?? previous?.bannerPath,
      alwaysOpen: store.open24Hours ?? previous?.alwaysOpen ?? false,
      openDays: hours.isNotEmpty
          ? hours.map((hour) => hour.day).toList(growable: false)
          : localHours,
      openingTime:
          hours.firstOrNull?.opens ??
          previous?.openingTime ??
          store.workingHours.split('-').firstOrNull ??
          '00:00',
      closingTime:
          hours.firstOrNull?.closes ??
          previous?.closingTime ??
          store.workingHours.split('-').lastOrNull ??
          '00:00',
      email: _serverValue(store.contactEmail) ?? previous?.email ?? '',
      mainPhone: phones.firstOrNull ?? '',
      additionalPhones: phones.skip(1).toList(growable: false),
      shortNumber:
          _serverValue(store.shortNumber) ?? previous?.shortNumber ?? '',
      latitude: store.latitude ?? previous?.latitude,
      longitude: store.longitude ?? previous?.longitude,
    );
  }

  StoreDraft copyWith({
    String? storeName,
    String? storeTitle,
    String? slogan,
    String? description,
    List<String>? categoryNames,
    String? city,
    String? address,
    String? legalTitle,
    String? logoPath,
    String? bannerPath,
    bool? alwaysOpen,
    List<String>? openDays,
    String? openingTime,
    String? closingTime,
    String? email,
    String? mainPhone,
    List<String>? additionalPhones,
    String? shortNumber,
    double? latitude,
    double? longitude,
    bool clearLogoPath = false,
    bool clearBannerPath = false,
    bool clearLocation = false,
  }) => StoreDraft(
    phoneNumber: phoneNumber,
    storeName: storeName ?? this.storeName,
    storeTitle: storeTitle ?? this.storeTitle,
    slogan: slogan ?? this.slogan,
    description: description ?? this.description,
    categoryNames: categoryNames ?? this.categoryNames,
    city: city ?? this.city,
    address: address ?? this.address,
    legalTitle: legalTitle ?? this.legalTitle,
    logoPath: clearLogoPath ? null : logoPath ?? this.logoPath,
    bannerPath: clearBannerPath ? null : bannerPath ?? this.bannerPath,
    alwaysOpen: alwaysOpen ?? this.alwaysOpen,
    openDays: openDays ?? this.openDays,
    openingTime: openingTime ?? this.openingTime,
    closingTime: closingTime ?? this.closingTime,
    email: email ?? this.email,
    mainPhone: mainPhone ?? this.mainPhone,
    additionalPhones: additionalPhones ?? this.additionalPhones,
    shortNumber: shortNumber ?? this.shortNumber,
    latitude: clearLocation ? null : latitude ?? this.latitude,
    longitude: clearLocation ? null : longitude ?? this.longitude,
  );

  static String _categoryDisplayName(String code) {
    final category = CategoryItem.categories
        .where((item) => item.apiCode == code.toUpperCase())
        .firstOrNull;
    return category?.label ?? code;
  }

  static String? _serverValue(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
