import '../../core/network/media_url.dart';
import 'store_stats.dart';
import '../enums/store_status.dart';
import 'store_application_request.dart';
import 'store_phone_number.dart';

class Store {
  const Store({
    required this.id,
    required this.name,
    this.category = '',
    this.categories = const [],
    this.logoUrl,
    this.bannerUrl,
    this.description = '',
    this.slogan,
    this.city,
    this.address,
    this.legalTitle,
    this.contactEmail,
    this.phoneNumbers = const [],
    this.shortNumber,
    this.phone = '',
    this.workingHours = '',
    this.workingHourEntries = const [],
    this.open24Hours,
    this.status = '',
    this.rejectionReason,
    this.reviewedAt,
    this.createdAt,
    this.stats,
    this.isOpen,
    this.openUntil,
  });

  final String id;
  final String name;
  final String category;
  final List<String> categories;
  final String? logoUrl;
  final String? bannerUrl;
  final String description;
  final String? slogan;
  final String? city;
  final String? address;
  final String? legalTitle;
  final String? contactEmail;
  final List<StorePhoneNumber> phoneNumbers;
  final String? shortNumber;
  final String phone;
  final String workingHours;
  final List<StoreWorkingHour> workingHourEntries;
  final bool? open24Hours;
  final String status;
  final String? rejectionReason;
  final DateTime? reviewedAt;
  final DateTime? createdAt;
  final StoreStats? stats;
  final bool? isOpen;
  final String? openUntil;

  String get fullName => name;
  String? get avatarUrl => logoUrl;
  StoreStatus get statusValue => StoreStatus.fromCode(status);

  factory Store.fromJson(Map<String, dynamic> json, {String? mediaOrigin}) {
    final nestedStore = json['store'] is Map
        ? Map<String, dynamic>.from(json['store'] as Map)
        : const <String, dynamic>{};
    final values = {...nestedStore, ...json};
    final phoneNumbers = _phoneNumbers(values['phoneNumbers']);
    return Store(
      id: '${values['id'] ?? values['sellerId'] ?? values['storeId'] ?? ''}',
      name:
          '${values['name'] ?? values['storeName'] ?? values['fullName'] ?? ''}',
      category: '${values['category'] ?? values['categoryName'] ?? ''}',
      categories: _strings(values['categories']),
      logoUrl: _resolveMedia(
        values['logoUrl'] as String? ??
            values['avatarUrl'] as String? ??
            values['logoPath'] as String?,
        mediaOrigin,
      ),
      bannerUrl: _resolveMedia(values['bannerUrl'] as String?, mediaOrigin),
      description: '${values['description'] ?? ''}',
      slogan: values['slogan'] as String?,
      city: values['city'] as String?,
      address: values['address'] as String?,
      legalTitle: values['legalTitle'] as String?,
      contactEmail: values['contactEmail'] as String?,
      phoneNumbers: phoneNumbers,
      shortNumber: values['shortNumber'] as String?,
      phone:
          '${values['phone'] ?? values['phoneNumber'] ?? phoneNumbers.firstOrNull?.fullNumber ?? ''}',
      workingHours: _workingHoursText(values['workingHours']),
      workingHourEntries: _workingHourEntries(values['workingHours']),
      open24Hours: values['open24Hours'] as bool?,
      status: '${values['status'] ?? ''}',
      rejectionReason: values['rejectionReason'] as String?,
      reviewedAt: DateTime.tryParse('${values['reviewedAt'] ?? ''}'),
      createdAt: DateTime.tryParse('${values['createdAt'] ?? ''}'),
      stats: values['stats'] is Map
          ? StoreStats.fromJson(
              Map<String, dynamic>.from(values['stats'] as Map),
            )
          : null,
      isOpen: (values['open'] ?? values['isOpen']) as bool?,
      openUntil: values['openUntil']?.toString(),
    );
  }

  static String? _resolveMedia(String? value, String? origin) =>
      resolveMediaUrl(value, origin: origin);

  static List<StorePhoneNumber> _phoneNumbers(Object? value) => value is List
      ? value
            .whereType<Map>()
            .map(
              (item) =>
                  StorePhoneNumber.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList(growable: false)
      : const [];

  static List<String> _strings(Object? value) => value is List
      ? value.whereType<String>().toList(growable: false)
      : const [];

  static List<StoreWorkingHour> _workingHourEntries(Object? value) =>
      value is List
      ? value
            .whereType<Map>()
            .map(
              (item) =>
                  StoreWorkingHour.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList(growable: false)
      : const [];

  static String _workingHoursText(Object? value) {
    if (value is! List) return value?.toString() ?? '';
    return value
        .whereType<Map>()
        .map((item) {
          final day = '${item['day'] ?? ''}'.trim();
          final opens = '${item['opens'] ?? ''}'.trim();
          final closes = '${item['closes'] ?? ''}'.trim();
          final hours = [
            opens,
            closes,
          ].where((part) => part.isNotEmpty).join('-');
          return [day, hours].where((part) => part.isNotEmpty).join(' · ');
        })
        .where((line) => line.isNotEmpty)
        .join(', ');
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    if (categories.isNotEmpty) 'categories': categories,
    if (logoUrl != null) 'logoUrl': logoUrl,
    if (bannerUrl != null) 'bannerUrl': bannerUrl,
    'description': description,
    if (slogan != null) 'slogan': slogan,
    if (city != null) 'city': city,
    if (address != null) 'address': address,
    if (legalTitle != null) 'legalTitle': legalTitle,
    if (contactEmail != null) 'contactEmail': contactEmail,
    if (phoneNumbers.isNotEmpty)
      'phoneNumbers': phoneNumbers.map((phone) => phone.toJson()).toList(),
    if (shortNumber != null) 'shortNumber': shortNumber,
    'phone': phone,
    'workingHours': workingHourEntries.isNotEmpty
        ? workingHourEntries.map((hour) => hour.toJson()).toList()
        : workingHours,
    if (open24Hours != null) 'open24Hours': open24Hours,
    'status': status,
    if (rejectionReason != null) 'rejectionReason': rejectionReason,
    if (reviewedAt != null) 'reviewedAt': reviewedAt!.toIso8601String(),
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (stats != null) 'stats': stats!.toJson(),
    if (isOpen != null) 'isOpen': isOpen,
    if (openUntil != null) 'openUntil': openUntil,
  };
}

extension StoreUi on Store {
  String get displayName => name.trim();
  String get categoryDisplay => category.trim();
  String get phoneDisplay => phone.trim();
  String get workingHoursDisplay => workingHours.trim();
  String get statusDisplay => status.trim().toUpperCase();
}
