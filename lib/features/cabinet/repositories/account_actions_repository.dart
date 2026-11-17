abstract interface class AccountActionsRepository {
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<void> requestPhoneChange({
    required String currentPassword,
    required String countryCode,
    required String phoneNumber,
  });

  Future<void> confirmPhoneChange({required String code});

  Future<void> deleteAccount({required String currentPassword});
}
