import 'package:vidsell/core/network/api_failure_logger.dart';

Map<String, dynamic> parseApiObject(Object? data, {String? objectKey}) {
  try {
    final value = data is Map && data['data'] is Map
        ? Map<String, dynamic>.from(data['data'] as Map)
        : data;
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected an object API response.');
    }
    final nested = objectKey == null ? null : value[objectKey];
    if (nested is Map) return Map<String, dynamic>.from(nested);
    return value;
  } catch (error, stackTrace) {
    debugLogApiFailure(error, stackTrace, rawBody: data);
    rethrow;
  }
}
