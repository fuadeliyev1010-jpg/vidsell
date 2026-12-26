import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/cabinet/repositories/account_actions_repository.dart';

class MockAccountActionsRepository implements AccountActionsRepository {
  MockAccountActionsRepository(this._sessionStore);

  final SessionStore _sessionStore;

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _sessionStore.clear();
  }

  @override
  Future<void> requestPhoneChange({
    required String currentPassword,
    required String countryCode,
    required String phoneNumber,
  }) async {}

  @override
  Future<void> confirmPhoneChange({required String code}) async {
    await _sessionStore.clear();
  }

  @override
  Future<void> deleteAccount({required String currentPassword}) async {
    await _sessionStore.clear();
  }
}
