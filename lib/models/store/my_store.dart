import '../../core/network/media_url.dart';
import 'store_stats.dart';
import '../enums/store_status.dart';
import 'store_application_request.dart';
import 'store_phone_number.dart';

class MyStore {
  const MyStore({
    this.id = '',
    required this.name,
    required this.category,
    required this.description,
    required this.phone,
    required this.workingHours,
    required this.status,
    required this.isOpen,
    this.slogan,
    this.city,
    this.address,
    this.legalTitle,
    this.contactEmail,
    this.phoneNumbers = const [],
    this.shortNumber,
    this.categories = const [],
    this.open24Hours,
    this.workingHourEntries = const [],
    this.logoUrl,
    this.bannerUrl,
    this.rejectionReason,
    this.statusLabel,
    this.reviewedAt,
    this.createdAt,
    this.stats,
    this.openUntil,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String category;
  final String? logoUrl;
  final String? bannerUrl;
  final String description;
  final String phone;
  final String workingHours;
  final String status;
  final bool isOpen;
  final String? slogan;
  final String? city;
  final String? address;
  final String? legalTitle;
  final String? contactEmail;
  final List<StorePhoneNumber> phoneNumbers;
  final String? shortNumber;
  final List<String> categories;
  final bool? open24Hours;
  final List<StoreWorkingHour> workingHourEntries;
  final String? rejectionReason;
  final String? statusLabel;
  final DateTime? reviewedAt;
  final DateTime? createdAt;
  final StoreStats? stats;
  final String? openUntil;
  final double? latitude;
  final double? longitude;

  StoreStatus get statusValue => StoreStatus.fromCode(status);

  factory MyStore.fromJson(Map<String, dynamic> json, {String? mediaOrigin}) {
    final phoneNumbers = _phoneNumbers(json['phoneNumbers']);
    final category = '${json['category'] ?? json['categoryName'] ?? ''}';
    final categories = _strings(json['categories']);
    final hours = _workingHourEntries(json['workingHours']);
    return MyStore(
      id: '${json['id'] ?? json['sellerId'] ?? json['storeId'] ?? ''}',
      name: '${json['name'] ?? json['storeName'] ?? ''}',
      category: category,
      categories: categories,
      slogan: json['slogan'] as String?,
      city: json['city'] as String?,
      address: json['address'] as String?,
      legalTitle: json['legalTitle'] as String?,
      contactEmail: json['contactEmail'] as String?,
      phoneNumbers: phoneNumbers,
      shortNumber: json['shortNumber'] as String?,
      logoUrl: resolveMediaUrl(
        json['logoUrl'] as String? ??
            json['avatarUrl'] as String? ??
            json['logoPath'] as String?,
        origin: mediaOrigin,
      ),
      bannerUrl: resolveMediaUrl(
        json['bannerUrl'] as String?,
        origin: mediaOrigin,
      ),
      description: '${json['description'] ?? ''}',
      phone:
          '${json['phone'] ?? json['phoneNumber'] ?? phoneNumbers.firstOrNull?.fullNumber ?? ''}',
      workingHours: _workingHoursText(json['workingHours']),
      workingHourEntries: hours,
      open24Hours: json['open24Hours'] as bool?,
      status: '${json['status'] ?? ''}',
      isOpen: (json['open'] ?? json['isOpen']) as bool? ?? false,
      rejectionReason: json['rejectionReason'] as String?,
      statusLabel: json['statusLabel'] as String?,
      reviewedAt: DateTime.tryParse('${json['reviewedAt'] ?? ''}'),
      createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}'),
      stats: json['stats'] is Map
          ? StoreStats.fromJson(Map<String, dynamic>.from(json['stats'] as Map))
          : null,
      openUntil: json['openUntil']?.toString(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    if (categories.isNotEmpty) 'categories': categories,
    if (slogan != null) 'slogan': slogan,
    if (city != null) 'city': city,
    if (address != null) 'address': address,
    if (legalTitle != null) 'legalTitle': legalTitle,
    if (contactEmail != null) 'contactEmail': contactEmail,
    if (phoneNumbers.isNotEmpty)
      'phoneNumbers': phoneNumbers.map((phone) => phone.toJson()).toList(),
    if (shortNumber != null) 'shortNumber': shortNumber,
    if (logoUrl != null) 'logoUrl': logoUrl,
    if (bannerUrl != null) 'bannerUrl': bannerUrl,
    'description': description,
    'phone': phone,
    'workingHours': workingHourEntries.isNotEmpty
        ? workingHourEntries.map((hour) => hour.toJson()).toList()
        : workingHours,
    'status': status,
    'isOpen': isOpen,
    if (open24Hours != null) 'open24Hours': open24Hours,
    if (rejectionReason != null) 'rejectionReason': rejectionReason,
    if (statusLabel != null) 'statusLabel': statusLabel,
    if (reviewedAt != null) 'reviewedAt': reviewedAt!.toIso8601String(),
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (stats != null) 'stats': stats!.toJson(),
    if (openUntil != null) 'openUntil': openUntil,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
  };

  static String _workingHoursText(Object? value) {
    if (value is! List) return value?.toString() ?? '';
    return value
        .whereType<Map>()
        .map((item) {
          final day = '${item['day'] ?? ''}'.trim();
          final opens = '${item['opens'] ?? ''}'.trim();
          final closes = '${item['closes'] ?? ''}'.trim();
          final time = [
            opens,
            closes,
          ].where((part) => part.isNotEmpty).join('-');
          return [day, time].where((part) => part.isNotEmpty).join(' · ');
        })
        .where((line) => line.isNotEmpty)
        .join(', ');
  }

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
}

extension MyStoreUi on MyStore {
  String get displayName => name.trim();
  String get categoryDisplay => category.trim();
  String get phoneDisplay => phone.trim();
  String get workingHoursDisplay => workingHours.trim();
  String get statusDisplay => status.trim().toUpperCase();
}
