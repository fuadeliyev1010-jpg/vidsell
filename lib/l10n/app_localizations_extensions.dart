import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/l10n/app_localizations.dart';

extension AppLocalizationsContext on BuildContext {
  /// Shorthand for `AppLocalizations.of(context)!`.
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}

extension AppLocalizationsErrorMessages on AppLocalizations {
  String localizedAuthError(String? code) => switch (code?.toUpperCase()) {
    'GOOGLE_NOT_LINKED' => googleNotLinked,
    'INVALID_OTP' || 'INVALID_VERIFICATION_CODE' => invalidOtpCode,
    'ACCOUNT_ALREADY_REGISTERED' => accountAlreadyRegistered,
    'IDENTIFIER_REQUIRED' => loginIdentifierRequired,
    'SERVER_UNAVAILABLE' => 'Sunucuya ulaşılamıyor, tekrar deneyin',
    'CONNECTIONTIMEOUT' || 'RECEIVETIMEOUT' || 'SENDTIMEOUT' => serverTimeout,
    'CONNECTIONERROR' => 'Sunucuya ulaşılamıyor, tekrar deneyin',
    _ => authRequestFailed,
  };

  String localizedApiError(Object error) {
    if (error is! ApiException) return genericError;
    if ((error.statusCode != null && error.statusCode! >= 500) ||
        {
          DioExceptionType.connectionTimeout,
          DioExceptionType.sendTimeout,
          DioExceptionType.receiveTimeout,
          DioExceptionType.connectionError,
        }.contains(error.underlyingType)) {
      return 'Sunucuya ulaşılamıyor, tekrar deneyin';
    }
    final code = (error.code ?? error.apiError?.messageKey ?? '')
        .trim()
        .toUpperCase();
    return switch (code) {
      'VALIDATION_FAILED' || 'ERROR.VALIDATION.FAILED' => genericError,
      'UNAUTHORIZED' || 'AUTHENTICATION_REQUIRED' => authRequestFailed,
      'FORBIDDEN' || 'ACCESS_DENIED' => permissionDenied,
      'NOT_FOUND' || 'RESOURCE_NOT_FOUND' => noResults,
      'ERROR_PRODUCT_STATUS_TRANSITION_NOT_ALLOWED' =>
        listingStatusTransitionNotAllowed,
      'STATUS_CHANGE_NOT_ALLOWED' => listingStatusTransitionNotAllowed,
      'ERROR_WALLET_INSUFFICIENT_BALANCE' ||
      'ERROR_INSUFFICIENT_BALANCE' ||
      'INSUFFICIENT_BALANCE' => promotionInsufficientBalance,
      'ERROR_PAYMENT_MOCK_DISABLED' => topUpPaymentUnavailable,
      'MONETIZATION_DISABLED' => 'Bu özellik şu anda kullanılamıyor',
      'SERVER_UNAVAILABLE' ||
      'CONNECTIONERROR' ||
      'CONNECTIONTIMEOUT' ||
      'RECEIVETIMEOUT' ||
      'SENDTIMEOUT' => 'Sunucuya ulaşılamıyor, tekrar deneyin',
      _ => genericError,
    };
  }
}
