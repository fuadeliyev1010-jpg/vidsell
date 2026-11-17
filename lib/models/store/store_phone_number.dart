class StorePhoneNumber {
  const StorePhoneNumber({
    required this.countryCode,
    required this.phoneNumber,
  });

  final String countryCode;
  final String phoneNumber;

  String get fullNumber => '$countryCode$phoneNumber';
  bool get hasNumber =>
      countryCode.trim().isNotEmpty && phoneNumber.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
    'countryCode': countryCode,
    'phoneNumber': phoneNumber,
  };

  factory StorePhoneNumber.fromJson(Map<String, dynamic> json) =>
      StorePhoneNumber(
        countryCode: '${json['countryCode'] ?? ''}',
        phoneNumber: '${json['phoneNumber'] ?? ''}',
      );
}
