import 'dart:io';

import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/media_url.dart';
import 'package:vidsell/core/utils/phone_validator.dart';
import 'package:vidsell/core/network/page_response_parser.dart';
import 'package:vidsell/models/common/page_response.dart';
import 'package:vidsell/features/discover/models/category_item.dart';
import 'package:vidsell/features/discover/models/store_draft.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/store/my_store.dart';
import 'package:vidsell/models/store/store.dart';
import 'package:vidsell/models/store/public_store_profile.dart';
import 'package:vidsell/models/store/store_application_request.dart';
import 'package:vidsell/models/store/store_statistics.dart';
import 'package:vidsell/models/store/update_store_request.dart';
import 'package:vidsell/models/store/store_phone_number.dart';

class ApiBusinessRepository implements BusinessRepository {
  ApiBusinessRepository(this._client);

  final ApiClient _client;
  StoreDraft? _currentDraft;
  bool _applicationSubmitted = false;
  MyStore? _applicationStore;

  @override
  StoreDraft? get currentDraft => _currentDraft;

  @override
  void saveDraft(StoreDraft draft) {
    _currentDraft = draft;
  }

  @override
  Future<MyStore> createStoreApplication(StoreDraft draft) async {
    saveDraft(draft);
    if (!_applicationSubmitted) {
      final data = await _client.post(
        '/storefronts/me/application',
        data: StoreApplicationRequest(
          name: draft.storeName.trim(),
          category: _categoryCode(draft.categoryNames.firstOrNull ?? ''),
          logoUrl: _remoteUrl(draft.logoPath),
          bannerUrl: _remoteUrl(draft.bannerPath),
          description: draft.description.trim(),
          city: draft.city.trim(),
          address: draft.address.trim(),
          legalTitle: _optional(draft.legalTitle),
          contactEmail: draft.email.trim(),
          phoneNumbers: _phoneNumbers(draft),
          shortNumber: _optional(draft.shortNumber),
          categories: _categoryCodes(draft.categoryNames),
          open24Hours: draft.alwaysOpen,
          latitude: draft.latitude,
          longitude: draft.longitude,
          workingHours: draft.alwaysOpen
              ? const []
              : [
                  for (final day in draft.openDays)
                    StoreWorkingHour(
                      day: day,
                      opens: draft.openingTime,
                      closes: draft.closingTime,
                    ),
                ],
        ).toJson(),
      );
      _applicationStore = await _myStoreFromMutationResponse(data);
      _applicationSubmitted = true;
    }

    try {
      final store = await _updateApplicationDetails(draft);
      _keepOnlyLocalTitle(draft);
      return store;
    } on ApiException catch (error) {
      throw StoreApplicationDetailsUpdateException(_applicationStore!, error);
    }
  }

  @override
  Future<MyStore> updateMyStore(StoreDraft draft) async {
    saveDraft(draft);
    final request = UpdateStoreRequest(
      name: draft.storeName.trim(),
      category: draft.categoryNames.isEmpty
          ? null
          : _categoryCode(draft.categoryNames.first),
      categories: _categoryCodes(draft.categoryNames),
      slogan: draft.slogan.trim(),
      description: draft.description.trim(),
      logoUrl: _remoteUrl(draft.logoPath),
      bannerUrl: _remoteUrl(draft.bannerPath),
      city: draft.city.trim(),
      address: draft.address.trim(),
      legalTitle: _optional(draft.legalTitle),
      contactEmail: draft.email.trim(),
      phoneNumbers: _phoneNumbers(draft),
      shortNumber: _optional(draft.shortNumber),
      open24Hours: draft.alwaysOpen,
      workingHours: [
        if (!draft.alwaysOpen)
          for (final day in draft.openDays)
            StoreWorkingHour(
              day: day,
              opens: draft.openingTime,
              closes: draft.closingTime,
            ),
      ],
      latitude: draft.latitude,
      longitude: draft.longitude,
    );
    final data = await _client.put('/storefronts/me', data: request.toJson());
    final store = await _myStoreFromMutationResponse(data);
    _keepOnlyLocalTitle(draft);
    return store;
  }

  Future<MyStore> _updateApplicationDetails(StoreDraft draft) async {
    final request = UpdateStoreRequest(
      name: draft.storeName.trim(),
      category: draft.categoryNames.isEmpty
          ? null
          : _categoryCode(draft.categoryNames.first),
      categories: _categoryCodes(draft.categoryNames),
      slogan: draft.slogan.trim(),
      description: draft.description.trim(),
      logoUrl: _remoteUrl(draft.logoPath),
      bannerUrl: _remoteUrl(draft.bannerPath),
      city: draft.city.trim(),
      address: draft.address.trim(),
      legalTitle: _optional(draft.legalTitle),
      contactEmail: draft.email.trim(),
      phoneNumbers: _phoneNumbers(draft),
      shortNumber: _optional(draft.shortNumber),
      open24Hours: draft.alwaysOpen,
      workingHours: [
        if (!draft.alwaysOpen)
          for (final day in draft.openDays)
            StoreWorkingHour(
              day: day,
              opens: draft.openingTime,
              closes: draft.closingTime,
            ),
      ],
      latitude: draft.latitude,
      longitude: draft.longitude,
    );
    final data = await _client.put('/storefronts/me', data: request.toJson());
    return _myStoreFromMutationResponse(data);
  }

  @override
  Future<MyStore> deactivateMyStore() =>
      _updateStatus('/storefronts/me/deactivate');

  @override
  Future<MyStore> reactivateMyStore() =>
      _updateStatus('/storefronts/me/reactivate');

  Future<MyStore> _updateStatus(String path) async {
    final data = await _client.post(path);
    return _myStoreFromMutationResponse(data);
  }

  Future<MyStore> _myStoreFromMutationResponse(Object? data) async {
    if (data is Map<String, dynamic>) {
      return MyStore.fromJson(data, mediaOrigin: _client.mediaOrigin);
    }
    if (data != null && data != '') {
      throw StateError('Invalid store response.');
    }
    final store = await fetchMyStore();
    if (store == null) {
      throw StateError('Store mutation succeeded but no store was returned.');
    }
    return store;
  }

  @override
  Future<void> deleteMyStore() =>
      throw UnsupportedError('Store deletion is not supported by the API.');

  @override
  Future<MyStore?> fetchMyStore() async {
    try {
      final data = await _client.get('/storefronts/me');
      if (data == null) return null;
      if (data is! Map<String, dynamic>) {
        throw StateError('Invalid store response.');
      }
      return MyStore.fromJson(data, mediaOrigin: _client.mediaOrigin);
    } on ApiException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<PublicStoreProfile?> fetchPublicStore(String sellerId) async {
    try {
      final data = await _client.get('/storefronts/$sellerId');
      if (data is! Map<String, dynamic>) {
        throw StateError('Invalid store response.');
      }
      return PublicStoreProfile.fromJson(
        data,
        mediaOrigin: _client.mediaOrigin,
      );
    } on ApiException catch (error) {
      if (error.statusCode == 404 && error.code == 'STORE_NOT_FOUND') {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<List<Store>> fetchPublicStores() async {
    final stores = <String, Store>{};
    for (var page = 1; ; page++) {
      final data = await _client.get(
        '/storefronts',
        queryParameters: {'page': page, 'size': 20},
      );
      if (data is! Map || data['items'] is! List) {
        throw const FormatException('Invalid storefront directory');
      }
      final result = parsePage(data, (item) {
        final seller = item['sellerId'];
        if (seller is! String || seller.isEmpty || item['store'] is! Map) {
          throw const FormatException('Invalid public store');
        }
        return Store.fromJson({
          ...item,
          'id': seller,
        }, mediaOrigin: _client.mediaOrigin);
      });
      for (final store in result.items) {
        stores[store.id] = store;
      }
      if (result.last || page >= result.totalPages) {
        return stores.values.toList();
      }
    }
  }

  @override
  Future<List<Product>> fetchPublicStoreProducts(
    String sellerId, {
    int page = 1,
  }) async {
    final data = await _client.get(
      '/storefronts/$sellerId/products',
      queryParameters: {'page': page},
    );
    return parsePage(
      data,
      (json) => Product.fromJson(json, mediaOrigin: _client.mediaOrigin),
    ).items;
  }

  @override
  Future<PageResponse<Product>> fetchPublicStoreProductPage(
    String sellerId, {
    int page = 1,
    int size = 20,
  }) async {
    final data = await _client.get(
      '/storefronts/$sellerId/products',
      queryParameters: {'page': page, 'size': size},
    );
    return parsePage(
      data,
      (json) => Product.fromJson(json, mediaOrigin: _client.mediaOrigin),
      requestedPage: page,
    );
  }

  @override
  Future<StoreStatistics> fetchMyStoreStatistics({String range = '7d'}) async {
    final data = await _client.get(
      '/storefronts/me/statistics',
      queryParameters: {'range': range},
    );
    if (data is! Map<String, dynamic>) {
      throw StateError('Invalid store statistics response.');
    }
    return StoreStatistics.fromJson(data);
  }

  String _categoryCode(String categoryName) {
    final categoryId = CategoryItem.categories
        .where(
          (category) =>
              category.label == categoryName || category.id == categoryName,
        )
        .map((category) => category.id)
        .firstOrNull;
    return switch (categoryId ?? categoryName.toUpperCase()) {
      'electronics' || 'ELECTRONICS' => 'ELECTRONICS',
      'vehicles' || 'TRANSPORT' => 'TRANSPORT',
      'real-estate' || 'REAL_ESTATE' => 'REAL_ESTATE',
      'home-appliances' || 'HOME_APPLIANCES' => 'HOME_APPLIANCES',
      'special-occasion-clothing' || 'SPECIAL_OCCASION' => 'SPECIAL_OCCASION',
      'cosmetics' || 'COSMETICS' => 'COSMETICS',
      _ => throw ArgumentError.value(categoryName, 'categoryName'),
    };
  }

  List<String> _categoryCodes(List<String> categoryNames) =>
      categoryNames.map(_categoryCode).toSet().toList(growable: false);

  List<StorePhoneNumber> _phoneNumbers(StoreDraft draft) {
    final numbers = [
      if (draft.mainPhone.trim().isNotEmpty) draft.mainPhone.trim(),
      ...draft.additionalPhones
          .map((phone) => phone.trim())
          .where((phone) => phone.isNotEmpty),
    ];
    return numbers
        .map((number) {
          final country = PhoneValidator.detect(number);
          if (country == null) {
            throw ArgumentError.value(number, 'phoneNumber');
          }
          return StorePhoneNumber(
            countryCode: country.dialCode,
            phoneNumber: PhoneValidator.national(country, number)!,
          );
        })
        .toList(growable: false);
  }

  String? _optional(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  String? _remoteUrl(String? value) {
    final text = value?.trim();
    if (text == null || text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (RegExp(r'^[A-Za-z]:[\\/]').hasMatch(text) ||
        (uri?.hasScheme == true &&
            uri?.scheme != 'http' &&
            uri?.scheme != 'https') ||
        RegExp(
          r'^/(?:private|tmp|var|data|storage|Users|home)/',
        ).hasMatch(text)) {
      return null;
    }
    if (uri != null &&
        uri.hasAuthority &&
        uri.host.isNotEmpty &&
        (uri.scheme == 'http' || uri.scheme == 'https')) {
      return text;
    }
    if (File(text).existsSync()) return null;
    final resolved = resolveMediaUrl(text, origin: _client.mediaOrigin);
    final resolvedUri = resolved == null ? null : Uri.tryParse(resolved);
    if (resolvedUri == null ||
        !resolvedUri.hasAuthority ||
        resolvedUri.host.isEmpty ||
        (resolvedUri.scheme != 'http' && resolvedUri.scheme != 'https')) {
      return null;
    }
    return resolved;
  }

  void _keepOnlyLocalTitle(StoreDraft draft) {
    _currentDraft = StoreDraft(
      phoneNumber: draft.phoneNumber,
      storeTitle: draft.storeTitle,
    );
  }
}
