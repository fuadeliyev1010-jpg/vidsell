import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/store/store_phone_number.dart';

Future<bool> callSeller(
  BuildContext context,
  StorePhoneNumber? phoneNumber, {
  Future<void> Function()? onCallStarted,
}) async {
  if (phoneNumber == null ||
      phoneNumber.countryCode.trim().isEmpty ||
      phoneNumber.phoneNumber.trim().isEmpty) {
    return false;
  }
  final dialablePhone = '${phoneNumber.countryCode}${phoneNumber.phoneNumber}'
      .replaceAll(RegExp(r'[^0-9+]'), '');
  final uri = Uri(scheme: 'tel', path: dialablePhone);

  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.callUnavailable)));
      }
      return false;
    }
    if (onCallStarted != null) await onCallStarted();
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.callUnavailable)));
    }
    return false;
  }
}
