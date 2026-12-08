// Package imports:
import 'package:booru_clients/nozomi.dart';

// Project imports:
import '../../../core/posts/post/types.dart';
import '../../../core/tags/categories/types.dart';
import '../../../core/tags/local/types.dart';
import '../../../foundation/path.dart' as path;
import 'types.dart';

NozomiPost postDtoToPost(
  NozomiPostDto e,
  PostMetadata? metadata,
) {
  final pages = switch (e.imageUrls) {
    final media when media.isNotEmpty => [
      for (final (i, m) in media.indexed)
        _pageFromMedia(m, e, hasThumbnail: i == 0),
    ],
    _ => [_pageFromMedia(e.primaryMedia, e, hasThumbnail: true)],
  };

  return NozomiPost.fromPages(
    id: e.id,
    pages: pages,
    pageIndex: 0,
    tags: e.allTags,
    isTranslated: _hasTranslation(e.allTags),
    createdAt: _parseNozomiDate(e.date),
    metadata: metadata,
    artistTagSet: e.artistTags.map((e) => e.tag).toSet(),
    characterTagSet: e.characterTags.map((e) => e.tag).toSet(),
    copyrightTagSet: e.copyrightTags.map((e) => e.tag).toSet(),
  );
}

NozomiPostPage _pageFromMedia(
  NozomiMediaDto? media,
  NozomiPostDto e, {
  required bool hasThumbnail,
}) {
  final mediaUrl = media?.mediaUrl ?? '';
  final isVideo = media?.isVideo ?? e.isVideo;
  final thumbnailUrl = switch (hasThumbnail) {
    true => media?.thumbnailUrl ?? '',
    false => '',
  };
  final previewUrl = thumbnailUrl.isNotEmpty ? thumbnailUrl : mediaUrl;
  final width = (media?.width ?? e.width)?.toDouble() ?? 0;
  final height = (media?.height ?? e.height)?.toDouble() ?? 0;
  final mediaAspectRatio = width <= 0 || height <= 0 ? null : width / height;
  final thumbnailAspectRatio = thumbnailUrl.isNotEmpty ? 1.0 : mediaAspectRatio;

  return NozomiPostPage(
    thumbnailUrl: previewUrl,
    sampleUrl: isVideo ? previewUrl : mediaUrl,
    originalUrl: mediaUrl,
    format: path.extension(mediaUrl),
    md5: media?.dataId ?? e.dataId,
    width: width,
    height: height,
    isVideo: isVideo,
    thumbnailAspectRatio: thumbnailAspectRatio,
    sampleAspectRatio: isVideo ? thumbnailAspectRatio : mediaAspectRatio,
    originalAspectRatio: mediaAspectRatio,
  );
}

bool _hasTranslation(Set<String> tags) {
  return tags.contains('translated') && !tags.contains('hard_translated');
}

DateTime? _parseNozomiDate(String? value) {
  if (value == null || value.isEmpty) return null;

  final normalized = value
      .replaceFirst(' ', 'T')
      .replaceFirstMapped(
        RegExp(r'([+-]\d{2})$'),
        (match) => '${match.group(1)}:00',
      );

  return DateTime.tryParse(normalized);
}

Iterable<TagInfo> postDtoToTagInfos(
  NozomiPostDto post,
  String siteHost,
) sync* {
  yield* _tagInfos(
    post.generalTags,
    siteHost,
    TagCategory.general().name,
  );
  yield* _tagInfos(
    post.artistTags,
    siteHost,
    TagCategory.artist().name,
  );
  yield* _tagInfos(
    post.copyrightTags,
    siteHost,
    TagCategory.copyright().name,
  );
  yield* _tagInfos(
    post.characterTags,
    siteHost,
    TagCategory.character().name,
  );
}

Iterable<TagInfo> _tagInfos(
  Iterable<NozomiTagDto> tags,
  String siteHost,
  String category,
) sync* {
  for (final tag in tags) {
    if (tag.tag.isEmpty) continue;

    yield TagInfo(
      siteHost: siteHost,
      tagName: tag.tag,
      category: category,
    );
  }
}
