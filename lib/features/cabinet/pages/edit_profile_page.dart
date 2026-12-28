import 'package:vidsell/features/home/page/store_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/utils/int_sizedbox_extention.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vidsell/features/cabinet/pages/basic_info_page.dart';
import 'package:vidsell/features/cabinet/pages/account_action_pages.dart';
import 'package:vidsell/models/user/user.dart';
import 'package:vidsell/features/cabinet/repositories/profile_repository.dart';
import 'package:vidsell/features/cabinet/widgets/cabin_appbar.dart';

import 'package:vidsell/l10n/app_localizations_extensions.dart';

class EditProfilePage extends StatefulWidget {
  final ProfileRepository? profileRepository;

  const EditProfilePage({super.key, this.profileRepository});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final ProfileRepository _profileRepository;
  late Future<User> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileRepository =
        widget.profileRepository ?? context.read<ProfileRepository>();
    _profileFuture = _profileRepository.fetchProfile();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      appBar: CabinAppbar(title: context.l10n.profileEdit),
      body: SafeArea(
        child: FutureBuilder<User>(
          future: _profileFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(24.w),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.l10n.localizedApiError(snapshot.error!),
                        style: AppTextStyle.primaryText.copyWith(
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: () => setState(
                          () => _profileFuture = _profileRepository
                              .fetchProfile(),
                        ),
                        child: Text(context.l10n.retry),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final profile = snapshot.data!;
            if (_saving) {
              return const Center(child: CircularProgressIndicator());
            }
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Column(
                children: [
                  _buildBasicInfoRow(context, profile),
                  16.height,
                  _buildAccountSettingsCard(context, profile),
                  16.height,
                  _buildProfileViewsCard(context, profile),
                  16.height,
                  _buildProfileManagementCard(context),
                  24.height,
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _editEmail(User user) async {
    final repository = _profileRepository;
    if (repository is! EmailRepository) return;
    final form = GlobalKey<FormState>();
    var input = user.email;
    final l = context.l10n;
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.email),
        content: Form(
          key: form,
          child: TextFormField(
            initialValue: input,
            maxLength: 255,
            keyboardType: TextInputType.emailAddress,
            onChanged: (v) => input = v.trim(),
            validator: (v) =>
                RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(input)
                ? null
                : l.invalidEmailAddress,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, input);
            },
            child: Text(l.save),
          ),
        ],
      ),
    );
    if (!mounted || value == null || value == user.email) return;
    setState(() => _saving = true);
    try {
      final updated = await (repository as EmailRepository).updateEmail(value);
      if (mounted) _profileFuture = Future.value(updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.localizedApiError(e))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool _saving = false;

  Widget _buildAccountSettingsCard(BuildContext context, User profile) {
    return Container(
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        children: [
          if (_profileRepository is EmailRepository)
            _buildSettingRow(
              iconPath: 'assets/icons/ic_baseline_messages.svg',
              title: context.l10n.email,
              subtitle: profile.email.isNotEmpty
                  ? profile.email
                  : context.l10n.profileEmailMissing,
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white70,
              ),
              onTap: () => _editEmail(profile),
            ),
          _buildDivider(),
          _buildSettingRow(
            iconPath: 'assets/icons/phone_icon.svg',
            title: context.l10n.phone,
            subtitle: profile.fullPhone,
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white70,
            ),
            onTap: () async {
              await context.goTo(const ChangePhonePage());
              if (mounted) {
                setState(
                  () => _profileFuture = _profileRepository.fetchProfile(),
                );
              }
            },
          ),
          _buildDivider(),
          _buildSettingRow(
            iconPath: 'assets/icons/solar_lock-linear.svg',
            title: context.l10n.changePassword,
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white70,
            ),
            onTap: () => context.goTo(const ChangePasswordPage()),
          ),
        ],
      ),
    );
  }

  Widget _buildBasicInfoRow(BuildContext context, User profile) {
    return InkWell(
      onTap: () async {
        final currentProfile = profile;
        if (!context.mounted) return;
        final updatedProfile = await context.goTo<User>(
          BasicInfoPage(
            initialName: currentProfile.name,
            initialAbout: currentProfile.about,
            initialAvatarUrl: currentProfile.avatarUrl,
            profileRepository: _profileRepository,
          ),
        );
        if (updatedProfile != null && mounted) {
          final profileFuture = Future.value(updatedProfile);
          setState(() {
            _profileFuture = profileFuture;
          });
        }
      },
      child: Container(
        constraints: BoxConstraints(minHeight: 68.h),
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColor.cardBackground,
          borderRadius: BorderRadius.circular(18.r),
        ),

        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18.r,
              backgroundColor: AppColor.surfaceHighlight,
              child: SvgPicture.asset(
                'assets/icons/profile-2.svg',
                width: 20.w,
                height: 20.h,
              ),
            ),
            12.width,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name.isNotEmpty
                        ? profile.name
                        : context.l10n.userProfile,
                    style: AppTextStyle.primaryText.copyWith(
                      color: Colors.white,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  2.height,
                  Text(
                    context.l10n.profileSummary,
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 10.sp,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white70),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileViewsCard(BuildContext context, User profile) {
    return Container(
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        children: [
          _buildSettingRow(
            iconPath: 'assets/icons/solar_eye-linear.svg',
            title: context.l10n.userProfile,
            subtitle: context.l10n.howOthersSeeProfile,
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white70,
            ),
            onTap: () => context.goTo(
              StorePage(
                storeName: profile.name,
                sellerFullName: profile.name,
                sellerId: profile.id,
                sellerAvatar: profile.avatarUrl,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileManagementCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        children: [
          _buildSettingRow(
            iconPath: 'assets/icons/delete_icon.svg',
            title: context.l10n.accountDelete,
            titleColor: const Color(0xFFFF5A5A),
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFFFF5A5A),
            ),
            onTap: () => showDeleteAccountDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingRow({
    required String iconPath,
    required String title,
    String? subtitle,
    required Widget trailing,
    Color titleColor = Colors.white,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Row(
          children: [
            SvgPicture.asset(iconPath, width: 20.w, height: 20.h),
            12.width,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyle.primaryText.copyWith(
                      color: titleColor,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null) ...[
                    4.height,
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: EdgeInsets.only(left: 20.w, right: 14.w),
      child: Divider(
        color: const Color(0xFF2A3542),
        height: 1.h,
        thickness: 1.h,
      ),
    );
  }
}
