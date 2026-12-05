import 'dart:async';
import 'dart:typed_data';

import 'package:cache_manager/cache_manager.dart';

/// Keeps cached images in memory, since disk writes only finish while real
/// time passes and would leave images loading forever under the fake clock.
final class MemoryImageCacheManager implements ImageCacheManager {
  final _files = <String, Uint8List>{};

  @override
  String generateCacheKey(String url, {String? customKey}) => customKey ?? url;

  @override
  Uint8List? getCachedFileBytes(String key, {Duration? maxAge}) => _files[key];

  @override
  String? getCachedFilePath(String key, {Duration? maxAge}) => null;

  @override
  bool hasValidCache(String key, {Duration? maxAge}) => _files.containsKey(key);

  @override
  Future<void> saveFile(String key, Uint8List bytes) async {
    _files[key] = bytes;
  }

  @override
  Future<void> clearCache(String key) async => _files.remove(key);

  @override
  Future<void> clearAllCache() async => _files.clear();

  @override
  void invalidateCacheDirectory() {}

  @override
  Future<void> dispose() async => _files.clear();
}
