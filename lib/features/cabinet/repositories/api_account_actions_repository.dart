import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/cabinet/repositories/account_actions_repository.dart';

class ApiAccountActionsRepository implements AccountActionsRepository {
  ApiAccountActionsRepository(this._client, this._sessionStore);

  final ApiClient _client;
  final SessionStore _sessionStore;

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _client.post(
      '/users/me/password',
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
    await _sessionStore.mutate(_sessionStore.clear);
  }

  @override
  Future<void> requestPhoneChange({
    required String currentPassword,
    required String countryCode,
    required String phoneNumber,
  }) async {
    await _client.post(
      '/users/me/phone/otp',
      data: {
        'currentPassword': currentPassword,
        'countryCode': countryCode,
        'phoneNumber': phoneNumber,
      },
    );
  }

  @override
  Future<void> confirmPhoneChange({required String code}) async {
    await _client.post('/users/me/phone/confirm', data: {'code': code});
    await _sessionStore.mutate(_sessionStore.clear);
  }

  @override
  Future<void> deleteAccount({required String currentPassword}) async {
    await _client.deleteWithBody(
      '/users/me',
      data: {'currentPassword': currentPassword},
    );
    await _sessionStore.mutate(_sessionStore.clear);
  }
}
