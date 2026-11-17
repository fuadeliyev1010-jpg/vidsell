import 'store_phone_number.dart';

class StoreApplicationRequest {
  const StoreApplicationRequest({
    required this.name,
    required this.category,
    this.logoUrl,
    this.bannerUrl,
    this.description,
    this.city,
    this.address,
    this.contactEmail = '',
    this.phoneNumbers = const [],
    this.shortNumber,
    this.categories = const [],
    this.open24Hours,
    this.workingHours = const [],
    this.latitude,
    this.longitude,
    this.legalTitle,
  });

  final String name;
  final String category;
  final String? logoUrl;
  final String? bannerUrl;
  final String? description;
  final String? city;
  final String? address;
  final String contactEmail;
  final List<StorePhoneNumber> phoneNumbers;
  final String? shortNumber;
  final List<String> categories;
  final bool? open24Hours;
  final List<StoreWorkingHour> workingHours;
  final double? latitude;
  final double? longitude;
  final String? legalTitle;

  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category,
    if (logoUrl != null) 'logoUrl': logoUrl,
    if (bannerUrl != null) 'bannerUrl': bannerUrl,
    if (description != null) 'description': description,
    if (city != null) 'city': city,
    if (address != null) 'address': address,
    'contactEmail': contactEmail,
    'phoneNumbers': phoneNumbers.map((phone) => phone.toJson()).toList(),
    if (shortNumber != null) 'shortNumber': shortNumber,
    if (categories.isNotEmpty) 'categories': categories,
    if (open24Hours != null) 'open24Hours': open24Hours,
    'workingHours': workingHours.map((hour) => hour.toJson()).toList(),
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    if (legalTitle != null) 'legalTitle': legalTitle,
  };

  factory StoreApplicationRequest.fromJson(
    Map<String, dynamic> json,
  ) => StoreApplicationRequest(
    name: '${json['name'] ?? ''}',
    category: '${json['category'] ?? ''}',
    logoUrl: json['logoUrl'] as String?,
    bannerUrl: json['bannerUrl'] as String?,
    description: json['description'] as String?,
    city: json['city'] as String?,
    address: json['address'] as String?,
    contactEmail: '${json['contactEmail'] ?? ''}',
    phoneNumbers: json['phoneNumbers'] is List
        ? (json['phoneNumbers'] as List)
              .whereType<Map>()
              .map(
                (phone) =>
                    StorePhoneNumber.fromJson(Map<String, dynamic>.from(phone)),
              )
              .toList(growable: false)
        : const [],
    shortNumber: json['shortNumber'] as String?,
    categories: json['categories'] is List
        ? (json['categories'] as List).whereType<String>().toList()
        : const [],
    open24Hours: json['open24Hours'] as bool?,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    legalTitle: json['legalTitle'] as String?,
    workingHours: json['workingHours'] is List
        ? (json['workingHours'] as List)
              .whereType<Map>()
              .map(
                (hour) =>
                    StoreWorkingHour.fromJson(Map<String, dynamic>.from(hour)),
              )
              .toList(growable: false)
        : const [],
  );
}

class StoreWorkingHour {
  const StoreWorkingHour({
    required this.day,
    required this.opens,
    required this.closes,
  });

  final String day;
  final String opens;
  final String closes;

  Map<String, dynamic> toJson() => {
    'day': day,
    'opens': opens,
    'closes': closes,
  };

  factory StoreWorkingHour.fromJson(Map<String, dynamic> json) =>
      StoreWorkingHour(
        day: '${json['day'] ?? ''}',
        opens: '${json['opens'] ?? ''}',
        closes: '${json['closes'] ?? ''}',
      );
}
