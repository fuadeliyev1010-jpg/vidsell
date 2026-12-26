import 'package:vidsell/models/store/store_application_request.dart';
import 'package:vidsell/models/store/store_phone_number.dart';

class UpdateStoreRequest {
  const UpdateStoreRequest({
    this.name,
    this.category,
    this.categories,
    this.slogan,
    this.logoUrl,
    this.bannerUrl,
    this.description,
    this.city,
    this.address,
    this.contactEmail,
    this.phoneNumbers,
    this.shortNumber,
    this.open24Hours,
    this.workingHours,
    this.latitude,
    this.longitude,
    this.legalTitle,
  });

  final String? name;
  final String? category;
  final List<String>? categories;
  final String? slogan;
  final String? logoUrl;
  final String? bannerUrl;
  final String? description;
  final String? city;
  final String? address;
  final String? contactEmail;
  final List<StorePhoneNumber>? phoneNumbers;
  final String? shortNumber;
  final bool? open24Hours;
  final List<StoreWorkingHour>? workingHours;
  final double? latitude;
  final double? longitude;
  final String? legalTitle;

  Map<String, dynamic> toJson() => {
    if (name != null) 'name': name,
    if (category != null) 'category': category,
    if (categories != null && categories!.isNotEmpty) 'categories': categories,
    if (slogan != null) 'slogan': slogan,
    if (logoUrl != null) 'logoUrl': logoUrl,
    if (bannerUrl != null) 'bannerUrl': bannerUrl,
    if (description != null) 'description': description,
    if (city != null) 'city': city,
    if (address != null) 'address': address,
    if (contactEmail != null) 'contactEmail': contactEmail,
    if (phoneNumbers != null && phoneNumbers!.isNotEmpty)
      'phoneNumbers': phoneNumbers!.map((phone) => phone.toJson()).toList(),
    if (shortNumber != null) 'shortNumber': shortNumber,
    if (open24Hours != null) 'open24Hours': open24Hours,
    if (workingHours != null)
      'workingHours': workingHours!.map((hour) => hour.toJson()).toList(),
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    if (legalTitle != null) 'legalTitle': legalTitle,
  };
}
