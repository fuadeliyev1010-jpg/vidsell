class PromotionPurchase {
  const PromotionPurchase({
    required this.id,
    required this.productId,
    required this.packageCode,
    required this.status,
    required this.amount,
    required this.currency,
    this.service,
    this.startsAt,
    this.endsAt,
    this.remainingRepeats,
    this.nextExecutionAt,
  });

  final String id;
  final String productId;
  final String packageCode;
  final String? service;
  final String status;
  final double? amount;
  final String currency;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int? remainingRepeats;
  final DateTime? nextExecutionAt;

  factory PromotionPurchase.fromJson(Map<String, dynamic> json) {
    final id = json['purchaseId'] ?? json['id'];
    final productId = json['productId'];
    final packageCode = json['packageCode'];
    final status = json['status'] ?? json['state'];
    final currency = json['currency'];
    if (id is! String ||
        id.isEmpty ||
        productId is! String ||
        packageCode is! String ||
        status is! String ||
        currency is! String) {
      throw const FormatException('Invalid promotion purchase response.');
    }
    final repeats = _intOrNull(json['repeats']);
    final repeatsDone = _intOrNull(json['repeatsDone']);
    return PromotionPurchase(
      id: id,
      productId: productId,
      packageCode: packageCode,
      service: json['service'] is String ? json['service'] as String : null,
      status: status,
      amount: _doubleOrNull(json['amount'] ?? json['chargedAmount']),
      currency: currency,
      startsAt: _date(json['startsAt'] ?? json['startedAt']),
      endsAt: _date(json['endsAt']),
      remainingRepeats:
          _intOrNull(json['remainingRepeats']) ??
          (repeats != null && repeatsDone != null
              ? (repeats - repeatsDone).clamp(0, repeats)
              : null),
      nextExecutionAt: _date(json['nextExecutionAt'] ?? json['nextBoostAt']),
    );
  }

  static double? _doubleOrNull(Object? value) =>
      value is num ? value.toDouble() : null;

  static int? _intOrNull(Object? value) => value is num ? value.toInt() : null;

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}
