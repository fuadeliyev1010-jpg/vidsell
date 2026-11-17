import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/image_upload_repository.dart';
import 'package:vidsell/models/common/image_response.dart';

void main() {
  test('parses image upload response metadata', () {
    final response = ImageResponse.fromJson({
      'url': '/uploads/logo.png',
      'contentType': 'image/png',
      'sizeBytes': 123,
      'width': 640,
      'height': 480,
    });

    expect(response.url, '/uploads/logo.png');
    expect(response.contentType, 'image/png');
    expect(response.sizeBytes, 123);
    expect(response.width, 640);
    expect(response.height, 480);
  });

  test(
    'uploads multipart file and resolves the returned relative URL',
    () async {
      final directory = await Directory.systemTemp.createTemp();
      addTearDown(() => directory.delete(recursive: true));
      final file = File(path.join(directory.path, 'logo.png'));
      await file.writeAsBytes([1, 2, 3]);

      final adapter = _ImageUploadAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'));
      dio.httpClientAdapter = adapter;
      final client = ApiClient(
        config: const AppConfig(
          apiBaseUrl: 'https://api.example.test/api/v1',
          useMockBackend: false,
        ),
        dio: dio,
      );
      addTearDown(() {
        client.dispose();
        dio.close(force: true);
      });

      final url = await ApiImageUploadRepository(client).uploadImage(file);

      expect(url, 'https://api.example.test/uploads/store/logo.png');
      expect(adapter.request?.method, 'POST');
      expect(adapter.request?.path, '/images');
      expect(adapter.request?.data, isA<FormData>());
      final form = adapter.request!.data as FormData;
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'logo.png');
      expect(adapter.contentType, contains('multipart/form-data'));
    },
  );
}

class _ImageUploadAdapter implements HttpClientAdapter {
  RequestOptions? request;
  String? contentType;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    request = options;
    contentType = options.headers[Headers.contentTypeHeader] as String?;
    return ResponseBody.fromString(
      jsonEncode({
        'url': '/uploads/store/logo.png',
        'contentType': 'image/png',
        'sizeBytes': 3,
        'width': 2,
        'height': 1,
      }),
      201,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
