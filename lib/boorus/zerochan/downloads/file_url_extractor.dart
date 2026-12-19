// Dart imports:
import 'dart:async';

// Package imports:
import 'package:booru_clients/zerochan.dart';

// Project imports:
import '../../../core/downloads/urls/types.dart';
import '../../../core/posts/post/types.dart';
import '../../../foundation/caching.dart';

class ZerochanDownloadFileUrlExtractor implements DownloadFileUrlExtractor {
  ZerochanDownloadFileUrlExtractor({
    required this.client,
  });

  final ZerochanClient client;
  final Cache<ZerochanDownloadUrls> cache = Cache(
    maxCapacity: 100,
    staleDuration: const Duration(minutes: 5),
  );
  final _pendingRequests = <String, Future<ZerochanDownloadUrls?>>{};

  @override
  Future<DownloadUrlData?> getDownloadFileUrl({
    required Post post,
    required String quality,
  }) async {
    if (quality == 'preview' && post.thumbnailImageUrl.trim().isNotEmpty) {
      return DownloadUrlData.urlOnly(
        post.thumbnailImageUrl,
        quality: 'preview',
      );
    }

    final urls = await _getUrls(post.id);
    if (urls == null) return null;

    DownloadUrlData? variant(String? url, String quality) =>
        url == null || url.trim().isEmpty
        ? null
        : DownloadUrlData.urlOnly(url, quality: quality);

    return switch (quality) {
      'preview' =>
        variant(urls.medium, 'preview') ?? variant(urls.small, 'preview'),
      'sample' when urls.large != urls.full =>
        variant(urls.large, 'sample') ?? variant(urls.full, 'original'),
      _ => variant(urls.full, 'original'),
    };
  }

  Future<ZerochanDownloadUrls?> _getUrls(int postId) async {
    final key = postId.toString();
    final cached = cache.get(key);
    if (cached != null) return cached;

    final pending = _pendingRequests[key];
    if (pending != null) return pending;

    late final Future<ZerochanDownloadUrls?> request;
    request = _fetchAndCache(key, postId);
    _pendingRequests[key] = request;

    try {
      return await request;
    } finally {
      if (identical(_pendingRequests[key], request)) {
        unawaited(_pendingRequests.remove(key));
      }
    }
  }

  Future<ZerochanDownloadUrls?> _fetchAndCache(String key, int postId) async {
    final urls = await client.getDownloadUrls(postId);
    if (urls?.isUseful ?? false) {
      cache.set(key, urls!);
    }

    return urls;
  }
}
