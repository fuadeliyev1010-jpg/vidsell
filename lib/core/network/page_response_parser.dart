import 'package:vidsell/core/network/api_failure_logger.dart';
import 'package:vidsell/models/common/page_response.dart';

PageResponse<T> parsePage<T>(
  dynamic data,
  T Function(Map<String, dynamic>) mapper, {
  String? itemKey,
  int? requestedPage,
}) {
  try {
    return PageResponse<T>.fromData(
      data,
      mapper,
      itemKey: itemKey,
      requestedPage: requestedPage,
    );
  } catch (error, stackTrace) {
    debugLogApiFailure(error, stackTrace, rawBody: data);
    rethrow;
  }
}
