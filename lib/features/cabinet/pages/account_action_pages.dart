import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/cabinet/repositories/account_actions_repository.dart';
import 'package:vidsell/features/login/page/login_page.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/features/cabinet/widgets/cabin_appbar.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  String? _currentError;
  String? _newError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _currentError = _currentPassword.text.isEmpty
          ? context.l10n.currentPasswordRequired
          : null;
      _newError = _newPassword.text.length < 8
          ? context.l10n.passwordMinimumLength
          : _newPassword.text.length > 72
          ? context.l10n.passwordMaximumLength
          : null;
    });
    if (_currentError != null || _newError != null) return;

    setState(() => _isSubmitting = true);
    try {
      await context.read<AccountActionsRepository>().changePassword(
        currentPassword: _currentPassword.text,
        newPassword: _newPassword.text,
      );
      if (!mounted) return;
      _goToLogin();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.localizedApiError(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _goToLogin() {
    context.read<AuthBloc>().add(const AuthSessionExpired());
    context.goAndClear(const LoginPage());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColor.primaryColor,
    appBar: CabinAppbar(title: context.l10n.changePassword),
    body: SafeArea(
      child: ListView(
        padding: EdgeInsets.all(20.w),
        children: [
          Text(
            context.l10n.passwordSessionsRevoked,
            style: TextStyle(color: Colors.white70, fontSize: 13.sp),
          ),
          SizedBox(height: 22.h),
          _AccountTextField(
            controller: _currentPassword,
            label: context.l10n.currentPassword,
            obscureText: true,
            errorText: _currentError,
          ),
          SizedBox(height: 14.h),
          _AccountTextField(
            controller: _newPassword,
            label: context.l10n.newPassword,
            obscureText: true,
            errorText: _newError,
          ),
          SizedBox(height: 24.h),
          _SubmitButton(
            label: context.l10n.save,
            isLoading: _isSubmitting,
            onPressed: _submit,
          ),
        ],
      ),
    ),
  );
}

class ChangePhonePage extends StatefulWidget {
  const ChangePhonePage({super.key});

  @override
  State<ChangePhonePage> createState() => _ChangePhonePageState();
}

class _ChangePhonePageState extends State<ChangePhonePage> {
  final _currentPassword = TextEditingController();
  final _countryCode = TextEditingController(text: '+994');
  final _phoneNumber = TextEditingController();
  final _code = TextEditingController();
  bool _codeRequested = false;
  bool _isSubmitting = false;
  String? _formError;

  @override
  void dispose() {
    _currentPassword.dispose();
    _countryCode.dispose();
    _phoneNumber.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    final countryCode = _countryCode.text.trim();
    final phoneNumber = _phoneNumber.text.trim();
    final countryValid = RegExp(r'^\+[1-9][0-9]{0,3}$').hasMatch(countryCode);
    final phoneValid = RegExp(r'^[0-9]{7,15}$').hasMatch(phoneNumber);
    setState(() {
      _formError = _currentPassword.text.isEmpty
          ? context.l10n.currentPasswordRequired
          : !countryValid || !phoneValid
          ? context.l10n.phoneNumberInvalid
          : null;
    });
    if (_formError != null) return;

    setState(() => _isSubmitting = true);
    try {
      await context.read<AccountActionsRepository>().requestPhoneChange(
        currentPassword: _currentPassword.text,
        countryCode: countryCode,
        phoneNumber: phoneNumber,
      );
      if (mounted) setState(() => _codeRequested = true);
    } catch (error) {
      if (mounted) {
        final message = _isOtpSendLimit(error)
            ? context.l10n.phoneOtpSendLimit
            : context.l10n.localizedApiError(error);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _confirmCode() async {
    final code = _code.text.trim();
    setState(() {
      _formError = RegExp(r'^[0-9]{6}$').hasMatch(code)
          ? null
          : context.l10n.phoneCodeInvalid;
    });
    if (_formError != null) return;

    setState(() => _isSubmitting = true);
    try {
      await context.read<AccountActionsRepository>().confirmPhoneChange(
        code: code,
      );
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthSessionExpired());
      context.goAndClear(const LoginPage());
    } catch (error) {
      if (mounted) {
        final message = _isOtpAttemptLimit(error)
            ? context.l10n.phoneOtpAttemptLimit
            : context.l10n.localizedApiError(error);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  bool _isOtpSendLimit(Object error) {
    final code = _errorCode(error);
    return error is ApiException &&
        (error.statusCode == 429 ||
            code.contains('OTP') &&
                (code.contains('RATE') || code.contains('LIMIT')));
  }

  bool _isOtpAttemptLimit(Object error) {
    final code = _errorCode(error);
    return error is ApiException &&
        (error.statusCode == 429 ||
            code.contains('OTP') &&
                (code.contains('ATTEMPT') ||
                    code.contains('LIMIT') ||
                    code.contains('RATE')));
  }

  String _errorCode(Object error) =>
      error is ApiException ? (error.code ?? '').toUpperCase() : '';

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColor.primaryColor,
    appBar: CabinAppbar(title: context.l10n.changePhone),
    body: SafeArea(
      child: ListView(
        padding: EdgeInsets.all(20.w),
        children: [
          Text(
            _codeRequested
                ? context.l10n.phoneSessionsRevoked
                : context.l10n.phoneOtpSendLimit,
            style: TextStyle(color: Colors.white70, fontSize: 13.sp),
          ),
          SizedBox(height: 22.h),
          if (!_codeRequested) ...[
            _AccountTextField(
              controller: _currentPassword,
              label: context.l10n.currentPassword,
              obscureText: true,
            ),
            SizedBox(height: 14.h),
            Row(
              children: [
                SizedBox(
                  width: 104.w,
                  child: _AccountTextField(
                    controller: _countryCode,
                    label: context.l10n.countryCode,
                    keyboardType: TextInputType.phone,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _AccountTextField(
                    controller: _phoneNumber,
                    label: context.l10n.phoneNumber,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ],
            ),
            if (_formError != null) ...[
              SizedBox(height: 8.h),
              _InlineError(_formError!),
            ],
            SizedBox(height: 22.h),
            _SubmitButton(
              label: context.l10n.sendVerificationCode,
              isLoading: _isSubmitting,
              onPressed: _requestCode,
            ),
          ] else ...[
            Text(
              context.l10n.phoneOtpAttemptLimit,
              style: TextStyle(color: Colors.white70, fontSize: 13.sp),
            ),
            SizedBox(height: 14.h),
            _AccountTextField(
              controller: _code,
              label: context.l10n.verificationCode,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
            ),
            if (_formError != null) ...[
              SizedBox(height: 8.h),
              _InlineError(_formError!),
            ],
            SizedBox(height: 22.h),
            _SubmitButton(
              label: context.l10n.confirm,
              isLoading: _isSubmitting,
              onPressed: _confirmCode,
            ),
          ],
        ],
      ),
    ),
  );
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  String? _error;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_password.text.isEmpty) {
      setState(() => _error = context.l10n.currentPasswordRequired);
      return;
    }
    setState(() {
      _error = null;
      _isSubmitting = true;
    });
    try {
      await context.read<AccountActionsRepository>().deleteAccount(
        currentPassword: _password.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = context.l10n.localizedApiError(error);
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: const Color(0xFF1E2638),
    title: Text(
      context.l10n.accountDelete,
      style: const TextStyle(color: Colors.white),
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.accountDeleteConsequences,
          style: const TextStyle(color: Colors.white70),
        ),
        SizedBox(height: 16.h),
        _AccountTextField(
          controller: _password,
          label: context.l10n.currentPassword,
          obscureText: true,
          errorText: _error,
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: _isSubmitting ? null : () => Navigator.pop(context, false),
        child: Text(context.l10n.cancel),
      ),
      TextButton(
        onPressed: _isSubmitting ? null : _delete,
        child: _isSubmitting
            ? SizedBox(
                width: 18.r,
                height: 18.r,
                child: const CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(
                context.l10n.accountDelete,
                style: const TextStyle(color: Colors.redAccent),
              ),
      ),
    ],
  );
}

Future<void> showDeleteAccountDialog(BuildContext context) async {
  final deleted = await showDialog<bool>(
    context: context,
    builder: (_) => const _DeleteAccountDialog(),
  );
  if (deleted != true || !context.mounted) return;
  context.read<AuthBloc>().add(const AuthSessionExpired());
  context.goAndClear(const LoginPage());
}

class _AccountTextField extends StatelessWidget {
  const _AccountTextField({
    required this.controller,
    required this.label,
    this.obscureText = false,
    this.keyboardType,
    this.inputFormatters,
    this.errorText,
  });

  final TextEditingController controller;
  final String label;
  final bool obscureText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? errorText;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    obscureText: obscureText,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(
      labelText: label,
      errorText: errorText,
      labelStyle: const TextStyle(color: Colors.white60),
      filled: true,
      fillColor: AppColor.bgSurfaceColor,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
    ),
  );
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 50.h,
    child: FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(backgroundColor: AppColor.activeColor),
      child: isLoading
          ? SizedBox(
              width: 20.r,
              height: 20.r,
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label),
    ),
  );
}

class _InlineError extends StatelessWidget {
  const _InlineError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    style: TextStyle(color: Colors.redAccent, fontSize: 12.sp),
  );
}
