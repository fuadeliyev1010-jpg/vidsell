import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:vidsell/core/storage/session_store.dart';
import 'package:vidsell/features/new_listing/repositories/api_video_repository.dart';
import 'package:vidsell/features/new_listing/repositories/video_repository.dart';

class UploadRecord {
  const UploadRecord({
    required this.owner,
    required this.productId,
    required this.title,
    this.videoId,
    this.extension = '.mp4',
    this.complete = false,
  });
  final String owner, productId, title;
  final String? videoId;
  final String extension;
  String get safeExtension =>
      RegExp(r'^\.[a-zA-Z0-9]{1,8}$').hasMatch(extension) ? extension : '.mp4';
  final bool complete;
  UploadRecord checkpoint(String? id, {bool complete = false}) => UploadRecord(
    owner: owner,
    productId: productId,
    title: title,
    videoId: id,
    extension: safeExtension,
    complete: complete,
  );
  Map<String, dynamic> toJson() => {
    'owner': owner,
    'product': productId,
    'title': title,
    'video': videoId,
    'extension': safeExtension,
    'complete': complete,
  };
  factory UploadRecord.fromJson(Map<String, dynamic> json) => UploadRecord(
    owner: json['owner'] as String,
    productId: json['product'] as String,
    title: json['title'] as String,
    videoId: json['video'] as String?,
    extension: json['extension'] as String? ?? '.mp4',
    complete: json['complete'] == true,
  );
}

/// Keep an app-private copy until both processing and tagging have succeeded.
/// The server has no per-user video index, so retain the completed IDs too.
class VideoLibrary {
  VideoLibrary(
    this.api,
    this.sessions, {
    this.directory = getApplicationSupportDirectory,
    required this.environment,
  });
  final VideoRepository api;
  final SessionStore sessions;
  final String environment;
  final Future<Directory> Function() directory;
  final _busy = <String>{};
  String _key(String value) =>
      utf8.encode(value).map((c) => c.toRadixString(16).padLeft(2, '0')).join();
  Future<String> owner() async {
    final id = (await sessions.read())?.user.id;
    if (id == null || id.isEmpty) throw StateError('Sign in required');
    return id;
  }

  Future<Directory> _folder(String user) async => Directory(
    path.join(
      (await directory()).path,
      'listing-videos',
      _key(environment),
      _key(user),
    ),
  );
  Future<void> _check(String expected) async {
    if (await owner() != expected) throw StateError('Account changed');
  }

  Future<List<UploadRecord>> records() async {
    final user = await owner();
    final root = await _folder(user);
    final items = <UploadRecord>[];
    if (await root.exists()) {
      await for (final entry in root.list(followLinks: false)) {
        if (entry is! File || !entry.path.endsWith('.json')) continue;
        final record = UploadRecord.fromJson(
          jsonDecode(await entry.readAsString()) as Map<String, dynamic>,
        );
        if (record.owner == user) items.add(record);
      }
    }
    await _check(user);
    return items..sort(
      (a, b) => a.complete == b.complete
          ? a.title.compareTo(b.title)
          : a.complete
          ? 1
          : -1,
    );
  }

  Future<T> _exclusive<T>(
    UploadRecord record,
    Future<T> Function(String base) action,
  ) async {
    await _check(record.owner);
    final root = await _folder(record.owner);
    await root.create(recursive: true);
    final base = path.join(root.path, _key(record.productId));
    if (!_busy.add(base)) throw StateError('Upload already in progress');
    try {
      return await action(base);
    } finally {
      _busy.remove(base);
    }
  }

  Future<void> _save(String base, UploadRecord record) async {
    final tmp = File('$base.tmp');
    await tmp.writeAsString(jsonEncode(record.toJson()), flush: true);
    await tmp.rename('$base.json');
  }

  Future<void> _remove(File file) async {
    if (await file.exists()) await file.delete();
  }

  Future<UploadRecord> attach(UploadRecord record, {String? source}) =>
      _exclusive(record, (base) async {
        final metadata = File('$base.json');
        File localCopy(UploadRecord item) =>
            File('$base.media${item.safeExtension}');
        var task = record;
        if (await metadata.exists()) {
          task = UploadRecord.fromJson(
            jsonDecode(await metadata.readAsString()) as Map<String, dynamic>,
          );
          if (task.owner != record.owner ||
              task.productId != record.productId) {
            throw StateError('Invalid upload');
          }
          if (task.complete) return task;
        } else {
          if (source == null) throw StateError('Upload discarded');
          final local = localCopy(task);
          try {
            await File(source).copy(local.path);
            await _save(base, task);
          } catch (_) {
            await _remove(local);
            rethrow;
          }
        }
        final local = localCopy(task);
        await _check(task.owner);
        if (task.videoId == null) {
          final video = await api.upload(local.path);
          if (video.id.isEmpty ||
              (video.ownerId.isNotEmpty && video.ownerId != task.owner)) {
            throw StateError('Invalid uploaded video');
          }
          task = task.checkpoint(video.id);
          await _save(base, task);
        }
        await _check(task.owner);
        final id = task.videoId!;
        try {
          final video = await api.waitUntilProcessed(id);
          await _check(task.owner);
          if (video.id != id ||
              (video.ownerId.isNotEmpty && video.ownerId != task.owner)) {
            throw StateError('Invalid video owner');
          }
          if (!video.productIds.contains(task.productId)) {
            await api.tagProduct(id, task.productId);
          }
        } on VideoProcessingFailed {
          await _save(base, task.checkpoint(null));
          rethrow;
        }
        final done = task.checkpoint(id, complete: true);
        await _save(base, done);
        await _remove(local);
        return done;
      });

  Future<void> discard(UploadRecord record) => _exclusive(record, (base) async {
    await _remove(File('$base.media${record.safeExtension}'));
    await _remove(File('$base.json'));
  });
  Future<void> delete(String videoId) async {
    final user = await owner();
    final known = await records();
    await _check(user);
    await api.deleteVideo(videoId);
    for (final item in known.where((item) => item.videoId == videoId)) {
      await discard(item);
    }
  }
}
