import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:vidsell/features/discover/models/city.dart';
import 'package:vidsell/features/discover/services/store_location_geocoder.dart';

void main() {
  test(
    'reverse geocoding returns a real address inside the selected city',
    () async {
      final adapter = _NominatimAdapter({
        'address': {
          'road': 'İstiklal Caddesi',
          'house_number': '10',
          'neighbourhood': 'Hüseyinağa',
          'city': 'İstanbul',
          'state': 'İstanbul',
          'country_code': 'tr',
        },
      });
      final dio = Dio(BaseOptions(baseUrl: 'https://nominatim.example.test'));
      dio.httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));
      final geocoder = NominatimStoreLocationGeocoder(dio: dio);

      final result = await geocoder.reverseGeocode(
        city: TurkishCityCatalog.find('İstanbul')!,
        point: const LatLng(41.0082, 28.9784),
      );

      expect(result.address, 'İstiklal Caddesi 10, Hüseyinağa');
      expect(result.latitude, 41.0082);
      expect(adapter.lastRequest?.path, '/reverse');
    },
  );

  test('reverse geocoding rejects a point outside the selected city', () async {
    final adapter = _NominatimAdapter({
      'address': {
        'road': 'Atatürk Caddesi',
        'city': 'Ankara',
        'state': 'Ankara',
        'country_code': 'tr',
      },
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://nominatim.example.test'));
    dio.httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));
    final geocoder = NominatimStoreLocationGeocoder(dio: dio);

    await expectLater(
      geocoder.reverseGeocode(
        city: TurkishCityCatalog.find('İstanbul')!,
        point: const LatLng(39.9334, 32.8597),
      ),
      throwsA(
        isA<StoreLocationException>().having(
          (error) => error.reason,
          'reason',
          StoreLocationFailureReason.cityMismatch,
        ),
      ),
    );
  });
}

class _NominatimAdapter implements HttpClientAdapter {
  _NominatimAdapter(this.response);

  final Map<String, dynamic> response;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      jsonEncode(response),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
