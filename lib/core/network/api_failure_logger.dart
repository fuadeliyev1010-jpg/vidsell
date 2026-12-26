import 'package:flutter/foundation.dart';

void debugLogApiFailure(
  Object error,
  StackTrace stackTrace, {
  Object? rawBody,
}) {
  if (!kDebugMode) return;
  debugPrint('[API failure] $error');
  if (rawBody != null) {
    debugPrint('[API failure] response=${_sanitize(rawBody)}');
  }
  debugPrintStack(stackTrace: stackTrace);
}

Object? _sanitize(Object? value) {
  if (value is Map) {
    return {
      for (final entry in value.entries)
        entry.key.toString(): _isSensitive(entry.key.toString())
            ? '[REDACTED]'
            : _sanitize(entry.value),
    };
  }
  if (value is List) return value.map(_sanitize).toList(growable: false);
  if (value is String) {
    return value
        .replaceAll(
          RegExp(
            r'("(?:access[_-]?token|refresh[_-]?token|token|password|otp|authorization)"\s*:\s*")[^"]*(")',
            caseSensitive: false,
          ),
          r'$1[REDACTED]$2',
        )
        .replaceAll(
          RegExp(r'\bBearer\s+\S+', caseSensitive: false),
          'Bearer [REDACTED]',
        );
  }
  return value;
}

bool _isSensitive(String key) => RegExp(
  r'token|password|otp|authorization|secret',
  caseSensitive: false,
).hasMatch(key);
