import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:vidsell/features/discover/models/city.dart';

class StoreLocationAddress {
  const StoreLocationAddress({
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  final String address;
  final double latitude;
  final double longitude;
}

class StoreLocationException implements Exception {
  const StoreLocationException(this.reason);

  final StoreLocationFailureReason reason;
}

enum StoreLocationFailureReason {
  cityMismatch,
  addressUnavailable,
  requestFailed,
}

abstract interface class StoreLocationGeocoder {
  Future<LatLng> findCityCenter(City city);

  Future<StoreLocationAddress> reverseGeocode({
    required City city,
    required LatLng point,
  });
}

class NominatimStoreLocationGeocoder implements StoreLocationGeocoder {
  NominatimStoreLocationGeocoder({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://nominatim.openstreetmap.org',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              headers: {
                'Accept': 'application/json',
                'User-Agent': 'VidSell/1.0 (az.vidsell.app)',
              },
            ),
          );

  final Dio _dio;
  static DateTime? _lastRequestAt;
  static Future<void> _rateLimitQueue = Future<void>.value();

  Future<void> _respectRateLimit() {
    final previous = _rateLimitQueue;
    final next = Completer<void>();
    _rateLimitQueue = next.future;
    return () async {
      try {
        await previous;
        final lastRequestAt = _lastRequestAt;
        if (lastRequestAt != null) {
          final elapsed = DateTime.now().difference(lastRequestAt);
          if (elapsed < const Duration(seconds: 1)) {
            await Future<void>.delayed(const Duration(seconds: 1) - elapsed);
          }
        }
        _lastRequestAt = DateTime.now();
      } finally {
        next.complete();
      }
    }();
  }

  @override
  Future<LatLng> findCityCenter(City city) async {
    try {
      await _respectRateLimit();
      final response = await _dio.get<List<dynamic>>(
        '/search',
        queryParameters: {
          'city': city.name,
          'country': 'Turkey',
          'format': 'jsonv2',
          'accept-language': 'tr',
          'addressdetails': 1,
          'limit': 1,
        },
      );
      final results = response.data;
      if (results == null || results.isEmpty) {
        throw const StoreLocationException(
          StoreLocationFailureReason.addressUnavailable,
        );
      }
      final result = Map<String, dynamic>.from(results.first as Map);
      final latitude = double.tryParse('${result['lat']}');
      final longitude = double.tryParse('${result['lon']}');
      final address = result['address'];
      final addressMap = address is Map
          ? Map<String, dynamic>.from(address)
          : const <String, dynamic>{};
      if (latitude == null ||
          longitude == null ||
          !_isInTurkey(addressMap) ||
          !_matchesCity(city, addressMap)) {
        throw const StoreLocationException(
          StoreLocationFailureReason.cityMismatch,
        );
      }
      return LatLng(latitude, longitude);
    } on StoreLocationException {
      rethrow;
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[StoreLocation] City lookup failed: $error\n$stackTrace');
      }
      throw const StoreLocationException(
        StoreLocationFailureReason.requestFailed,
      );
    }
  }

  @override
  Future<StoreLocationAddress> reverseGeocode({
    required City city,
    required LatLng point,
  }) async {
    try {
      await _respectRateLimit();
      final response = await _dio.get<Map<String, dynamic>>(
        '/reverse',
        queryParameters: {
          'lat': point.latitude,
          'lon': point.longitude,
          'format': 'jsonv2',
          'accept-language': 'tr',
          'addressdetails': 1,
          'zoom': 18,
        },
      );
      final data = response.data;
      final address = data?['address'];
      final addressMap = address is Map
          ? Map<String, dynamic>.from(address)
          : const <String, dynamic>{};
      if (!_isInTurkey(addressMap)) {
        throw const StoreLocationException(
          StoreLocationFailureReason.cityMismatch,
        );
      }
      if (!_matchesCity(city, addressMap)) {
        throw const StoreLocationException(
          StoreLocationFailureReason.cityMismatch,
        );
      }

      final street = [
        addressMap['road'],
        addressMap['house_number'],
      ].whereType<String>().where((part) => part.trim().isNotEmpty).join(' ');
      final area = [
        addressMap['neighbourhood'] ?? addressMap['quarter'],
        addressMap['suburb'],
      ].whereType<String>().where((part) => part.trim().isNotEmpty).firstOrNull;
      final formatted = [street, ?area].join(', ');
      if (formatted.isEmpty) {
        throw const StoreLocationException(
          StoreLocationFailureReason.addressUnavailable,
        );
      }
      return StoreLocationAddress(
        address: formatted,
        latitude: point.latitude,
        longitude: point.longitude,
      );
    } on StoreLocationException {
      rethrow;
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint(
          '[StoreLocation] Reverse lookup failed: $error\n$stackTrace',
        );
      }
      throw const StoreLocationException(
        StoreLocationFailureReason.requestFailed,
      );
    }
  }

  bool _isInTurkey(Map<String, dynamic> address) =>
      '${address['country_code']}'.toLowerCase() == 'tr';

  bool _matchesCity(City city, Map<String, dynamic> address) {
    final expected = TurkishCityCatalog.normalize(city.name);
    return [
      address['city'],
      address['town'],
      address['province'],
      address['state'],
      address['municipality'],
    ].whereType<String>().any(
      (candidate) => TurkishCityCatalog.normalize(candidate) == expected,
    );
  }
}
