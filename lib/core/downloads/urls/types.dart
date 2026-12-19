// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:coreutils/coreutils.dart';
import 'package:equatable/equatable.dart';

// Project imports:
import '../../boorus/booru/types.dart';
import '../../posts/post/types.dart';
import '../content_hash.dart';

class DownloadUrlData extends Equatable {
  const DownloadUrlData({
    required this.url,
    required this.cookie,
    this.quality,
    this.fileSize,
  });

  const DownloadUrlData.urlOnly(
    this.url, {
    this.quality,
    this.fileSize,
  }) : cookie = null;

  final String url;
  final String? cookie;

  /// The variant actually returned, including any fallback.
  final String? quality;
  final int? fileSize;

  @override
  List<Object?> get props => [url, cookie, quality, fileSize];
}

/// Some sites reuse the original URL when a smaller variant is unavailable.
String downloadQualityForUrl(Post post, String url) => switch (url) {
  '' => 'unknown',
  _ when url == post.originalImageUrl => 'original',
  _ when url == post.thumbnailImageUrl => 'preview',
  _ when url == post.sampleImageUrl || (post.isVideo && url == post.videoUrl) =>
    'sample',
  _ => 'unknown',
};

final class ResolvedDownloadMedia extends Equatable {
  const ResolvedDownloadMedia._({
    required this.url,
    required this.cookie,
    required this.sitePostId,
    required this.pageIndex,
    required this.quality,
    required this.extension,
    required this.fileSize,
    required this.contentHash,
    required this.isVideo,
  });

  factory ResolvedDownloadMedia.fromPost(
    Post post,
    DownloadUrlData data, {
    BooruType booru = BooruType.unknown,
  }) {
    final quality = data.quality ?? downloadQualityForUrl(post, data.url);
    final original = quality == 'original';
    final suffix = _mediaExtension(urlExtension(data.url));
    final extension = suffix.isEmpty && original
        ? _mediaExtension(post.format)
        : suffix;
    final fileSize = switch (data.fileSize) {
      final size? when size > 0 => size,
      _ when original && post.fileSize > 0 => post.fileSize,
      _ => null,
    };

    return ResolvedDownloadMedia._(
      url: data.url,
      cookie: data.cookie,
      sitePostId: post.sitePostId,
      pageIndex: post.pageIndex,
      quality: quality,
      extension: extension,
      fileSize: fileSize,
      contentHash: original ? ContentHash.fromPost(post, booru) : null,
      isVideo:
          isFormatVideo(extension) ||
          (extension.isEmpty && post.isVideo && data.url == post.videoUrl),
    );
  }

  final String url;
  final String? cookie;
  final String? sitePostId;
  final int pageIndex;
  final String quality;
  final String extension;
  final int? fileSize;
  final ContentHash? contentHash;
  final bool isVideo;

  @override
  List<Object?> get props => [
    url,
    cookie,
    sitePostId,
    pageIndex,
    quality,
    extension,
    fileSize,
    contentHash,
    isVideo,
  ];
}

String _mediaExtension(String value) {
  final ext = value.startsWith('.') ? value.substring(1) : value;
  // Shimmie can route media through index.php and Hybooru uses .thumbnail.
  return switch (ext.toLowerCase()) {
    'php' || 'thumbnail' => '',
    final extension => extension,
  };
}

abstract interface class DownloadFileUrlExtractor {
  Future<DownloadUrlData?> getDownloadFileUrl({
    required Post post,
    required String quality,
  });
}

abstract interface class DownloadSourceProvider {
  List<DownloadSource> getDownloadSources(BuildContext context, Post post);
}

class DownloadSource extends Equatable {
  const DownloadSource({
    required this.url,
    required this.name,
    this.quality,
    this.fileSize,
  });

  const DownloadSource.preview({required String name})
    : this(url: '', name: name, quality: 'preview');

  const DownloadSource.sample({required String name})
    : this(url: '', name: name, quality: 'sample');

  const DownloadSource.original({required String name})
    : this(url: '', name: name, quality: 'original');

  final String url;
  final String name;
  final String? quality;
  final int? fileSize;

  @override
  List<Object?> get props => [url, name, quality, fileSize];
}
