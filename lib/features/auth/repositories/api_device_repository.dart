import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/features/auth/repositories/device_repository.dart';

class ApiDeviceRepository implements DeviceRepository {
  ApiDeviceRepository(this._client);

  final ApiClient _client;

  @override
  Future<void> register({
    required String token,
    required DevicePlatform platform,
  }) async {
    await _client.put(
      '/devices',
      data: {'token': token, 'platform': platform.name.toUpperCase()},
    );
  }

  @override
  Future<void> unregister({required String token}) async {
    await _client.deleteWithBody('/devices', data: {'token': token});
  }
}
