import 'package:vidsell/models/video/video.dart';

abstract interface class VideoRepository {
  Future<Video> upload(String filePath);

  Future<Video> get(String videoId);

  Future<Video> waitUntilProcessed(String videoId);

  Future<void> tagProduct(String videoId, String productId);
  Future<List<String>> taggedProducts(String videoId);
  Future<void> untagProduct(String videoId, String productId);
  Future<void> deleteVideo(String videoId);

  Future<Video> pause(String videoId);

  Future<Video> resume(String videoId);
}
