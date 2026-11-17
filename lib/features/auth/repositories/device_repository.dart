enum DevicePlatform { android, ios, web }

abstract interface class DeviceRepository {
  Future<void> register({
    required String token,
    required DevicePlatform platform,
  });

  Future<void> unregister({required String token});
}
