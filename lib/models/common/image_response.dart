class ImageResponse {
  const ImageResponse({
    required this.url,
    this.contentType,
    this.sizeBytes,
    this.width,
    this.height,
  });

  final String url;
  final String? contentType;
  final int? sizeBytes;
  final int? width;
  final int? height;

  factory ImageResponse.fromJson(Map<String, dynamic> json) => ImageResponse(
    url: '${json['url'] ?? ''}',
    contentType: json['contentType'] as String?,
    sizeBytes: _intOrNull(json['sizeBytes']),
    width: _intOrNull(json['width']),
    height: _intOrNull(json['height']),
  );

  static int? _intOrNull(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value');
}
