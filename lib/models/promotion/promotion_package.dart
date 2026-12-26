import '../enums/promotion_type.dart';

class PromotionCatalog {
  const PromotionCatalog({
    required this.freeQuotaConfigured,
    required this.packages,
  });

  final bool freeQuotaConfigured;
  final List<PromotionPackage> packages;

  factory PromotionCatalog.fromJson(Map<String, dynamic> json) {
    final freeQuotaConfigured = json['freeQuotaConfigured'];
    final packages = json['packages'];
    if (freeQuotaConfigured is! bool || packages is! List) {
      throw const FormatException('Invalid promotion packages response.');
    }
    return PromotionCatalog(
      freeQuotaConfigured: freeQuotaConfigured,
      packages: packages
          .map((item) {
            if (item is! Map) {
              throw const FormatException('Invalid promotion package.');
            }
            return PromotionPackage.fromJson(Map<String, dynamic>.from(item));
          })
          .toList(growable: false),
    );
  }
}

class PromotionPackage {
  const PromotionPackage({
    required this.code,
    required this.service,
    required this.name,
    required this.price,
    required this.currency,
    this.durationDays,
    this.repeatCount,
    this.intervalHours,
  });

  final String code;
  final PromotionType service;
  final String name;
  final int? durationDays;
  final int? repeatCount;
  final int? intervalHours;
  final double price;
  final String currency;

  factory PromotionPackage.fromJson(Map<String, dynamic> json) {
    final code = json['code'];
    final service = json['service'] ?? json['type'];
    final name = json['name'];
    final price = json['price'];
    final currency = json['currency'];
    if (code is! String ||
        code.trim().isEmpty ||
        service is! String ||
        (name != null && name is! String) ||
        price is! num ||
        currency is! String ||
        currency.trim().isEmpty) {
      throw const FormatException('Invalid promotion package.');
    }
    final parsedService = PromotionType.fromCode(service);
    if (parsedService == null || parsedService == PromotionType.unknown) {
      throw const FormatException('Invalid promotion package service.');
    }
    return PromotionPackage(
      code: code,
      service: parsedService,
      name: name as String? ?? '',
      durationDays: _intOrNull(json['durationDays'] ?? json['days']),
      repeatCount: _intOrNull(json['repeatCount'] ?? json['repeats']),
      intervalHours: _intOrNull(json['intervalHours']),
      price: price.toDouble(),
      currency: currency,
    );
  }

  static int? _intOrNull(Object? value) => value is num ? value.toInt() : null;
}
