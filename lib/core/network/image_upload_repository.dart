import 'dart:io';

import 'package:dio/dio.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/api_response_parser.dart';
import 'package:vidsell/core/network/media_url.dart';
import 'package:vidsell/models/common/image_response.dart';

abstract interface class ImageUploadRepository {
  Future<String> uploadImage(
    File file, {
    void Function(int sent, int total)? onProgress,
  });
}

class ApiImageUploadRepository implements ImageUploadRepository {
  ApiImageUploadRepository(this._client);

  final ApiClient _client;

  @override
  Future<String> uploadImage(
    File file, {
    void Function(int sent, int total)? onProgress,
  }) async {
    if (!await file.exists()) {
      throw FileSystemException('Image file does not exist.', file.path);
    }
    if (await file.length() == 0) {
      throw ArgumentError.value(file.path, 'file', 'Image file is empty.');
    }

    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(file.path),
    });
    final data = await _client.postMultipart(
      '/images',
      data: form,
      onSendProgress: onProgress,
    );
    final response = ImageResponse.fromJson(parseApiObject(data));
    if (response.url.trim().isEmpty) {
      throw const FormatException('Image upload response has no URL.');
    }
    return resolveMediaUrl(response.url, origin: _client.mediaOrigin) ??
        response.url;
  }
}

class MockImageUploadRepository implements ImageUploadRepository {
  @override
  Future<String> uploadImage(
    File file, {
    void Function(int sent, int total)? onProgress,
  }) {
    throw UnsupportedError('Image upload is unavailable in mock mode.');
  }
}
