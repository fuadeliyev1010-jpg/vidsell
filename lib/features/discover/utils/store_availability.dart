import 'package:vidsell/core/network/api_exception.dart';

bool isStoreUnavailableUntilApproved(Object? error) =>
    error is ApiException &&
    (error.statusCode == 400 ||
        error.statusCode == 403 ||
        error.statusCode == 404);
