import '../../core/network/media_url.dart';
import 'store_phone_number.dart';

class PublicStoreProfile {
  const PublicStoreProfile({
    required this.sellerId,
    this.fullName,
    this.avatarUrl,
    this.storeName,
    this.storeStatus,
    this.category,
    this.categories = const [],
    this.description,
    this.logoUrl,
    this.bannerUrl,
    this.address,
    this.legalTitle,
    this.city,
    this.contactEmail,
    this.phoneNumbers = const [],
    this.shortNumber,
    this.contactNumber,
    this.email,
    this.open24Hours,
    this.workingHours = const [],
    this.isOpen,
    this.opensAt,
    this.closesAt,
    this.products,
    this.views,
    this.followers,
  });

  final String sellerId;
  final String? fullName;
  final String? avatarUrl;
  final String? storeName;
  final String? storeStatus;
  final String? category;
  final List<String> categories;
  final String? description;
  final String? logoUrl;
  final String? bannerUrl;
  final String? address;
  final String? legalTitle;
  final String? city;
  final String? contactEmail;
  final List<StorePhoneNumber> phoneNumbers;
  final String? shortNumber;
  final String? contactNumber;
  final String? email;
  final bool? open24Hours;
  final List<Map<String, dynamic>> workingHours;
  final bool? isOpen;
  final String? opensAt;
  final String? closesAt;
  final int? products;
  final int? views;
  final int? followers;

  // TODO(api): seller phone not in ProductResponse/StoreProfileResponse.
  factory PublicStoreProfile.fromJson(
    Map<String, dynamic> json, {
    String? mediaOrigin,
  }) {
    final profile = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    final store = profile['store'] is Map
        ? Map<String, dynamic>.from(profile['store'] as Map)
        : const <String, dynamic>{};
    final stats = profile['stats'] is Map
        ? Map<String, dynamic>.from(profile['stats'] as Map)
        : const <String, dynamic>{};
    final hours = store['workingHours'];
    final phoneNumbers = store['phoneNumbers'] is List
        ? (store['phoneNumbers'] as List)
              .whereType<Map>()
              .map(
                (item) =>
                    StorePhoneNumber.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList(growable: false)
        : const <StorePhoneNumber>[];
    final categories = store['categories'] is List
        ? (store['categories'] as List).whereType<String>().toList()
        : const <String>[];
    return PublicStoreProfile(
      sellerId: '${profile['id'] ?? ''}',
      fullName: _nonEmpty(profile['fullName']),
      avatarUrl: _resolve(profile['avatarUrl'] as String?, mediaOrigin),
      storeName: _nonEmpty(store['name']),
      storeStatus: _nonEmpty(store['status'])?.toUpperCase(),
      category: _nonEmpty(store['category']),
      categories: categories,
      description: _nonEmpty(store['description']),
      logoUrl: _resolve(store['logoUrl'] as String?, mediaOrigin),
      bannerUrl: _resolve(store['bannerUrl'] as String?, mediaOrigin),
      address: _nonEmpty(store['address']),
      legalTitle: _nonEmpty(store['legalTitle']),
      city: _nonEmpty(store['city']),
      contactEmail: _nonEmpty(store['contactEmail']),
      phoneNumbers: phoneNumbers,
      shortNumber: _nonEmpty(store['shortNumber']),
      contactNumber: _nonEmpty(store['contactNumber'] ?? store['phone']),
      email: _nonEmpty(store['contactEmail']),
      open24Hours: store['open24Hours'] as bool?,
      workingHours: hours is List
          ? hours
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList(growable: false)
          : const [],
      isOpen: store['open'] as bool?,
      opensAt: _nonEmpty(store['opensAt']),
      closesAt: _nonEmpty(store['closesAt']),
      products: _intOrNull(stats['products']),
      views: _intOrNull(stats['views']),
      followers: _intOrNull(stats['followers']),
    );
  }

  static String? _resolve(String? value, String? origin) {
    if (origin == null) return _nonEmpty(value);
    return resolveMediaUrl(value, origin: origin);
  }

  static String? _nonEmpty(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static int? _intOrNull(Object? value) => value is num
      ? value.toInt()
      : value == null
      ? null
      : int.tryParse('$value');
}
