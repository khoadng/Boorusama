// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../../../core/posts/post/types.dart';
import '../../../core/posts/rating/types.dart';
import '../../../core/posts/sources/types.dart';

class NozomiPostPage extends Equatable {
  const NozomiPostPage({
    required this.thumbnailUrl,
    required this.sampleUrl,
    required this.originalUrl,
    required this.format,
    required this.md5,
    required this.width,
    required this.height,
    required this.isVideo,
    required this.thumbnailAspectRatio,
    required this.sampleAspectRatio,
    required this.originalAspectRatio,
  });

  final String thumbnailUrl;
  final String sampleUrl;
  final String originalUrl;
  final String format;
  final String md5;
  final double width;
  final double height;
  final bool isVideo;
  final double? thumbnailAspectRatio;
  final double? sampleAspectRatio;
  final double? originalAspectRatio;

  @override
  List<Object?> get props => [md5, originalUrl];
}

class NozomiPost extends SimplePost
    implements PostMediaAspectRatios, PostPages<NozomiPost> {
  NozomiPost({
    required super.id,
    required super.thumbnailImageUrl,
    required super.sampleImageUrl,
    required super.originalImageUrl,
    required super.tags,
    required super.rating,
    required super.hasComment,
    required super.isTranslated,
    required super.hasParentOrChildren,
    required super.source,
    required super.score,
    required super.duration,
    required super.fileSize,
    required super.format,
    required super.hasSound,
    required super.height,
    required super.md5,
    required super.videoThumbnailUrl,
    required super.videoUrl,
    required super.width,
    required super.uploaderId,
    required super.createdAt,
    required super.uploaderName,
    required super.metadata,
    required this.thumbnailMediaAspectRatio,
    required this.sampleMediaAspectRatio,
    required this.originalMediaAspectRatio,
    required this.videoThumbnailMediaAspectRatio,
    required this.videoMediaAspectRatio,
    required this.artistTagSet,
    required this.characterTagSet,
    required this.copyrightTagSet,
    this.pages = const [],
    this.pageIndex = 0,
  });

  factory NozomiPost.fromPages({
    required int id,
    required List<NozomiPostPage> pages,
    required int pageIndex,
    required Set<String> tags,
    required bool isTranslated,
    required DateTime? createdAt,
    required PostMetadata? metadata,
    required Set<String> artistTagSet,
    required Set<String> characterTagSet,
    required Set<String> copyrightTagSet,
  }) {
    final page = pages[pageIndex];

    return NozomiPost(
      id: id,
      thumbnailImageUrl: page.thumbnailUrl,
      sampleImageUrl: page.sampleUrl,
      originalImageUrl: page.originalUrl,
      tags: tags,
      rating: Rating.unknown,
      hasComment: false,
      isTranslated: isTranslated,
      hasParentOrChildren: false,
      source: PostSource.none(),
      score: 0,
      duration: kNoduration,
      fileSize: 0,
      format: page.format,
      hasSound: page.isVideo ? null : false,
      height: page.height,
      md5: page.md5,
      videoThumbnailUrl: page.isVideo ? page.thumbnailUrl : '',
      videoUrl: page.isVideo ? page.originalUrl : '',
      width: page.width,
      uploaderId: null,
      uploaderName: null,
      createdAt: createdAt,
      metadata: metadata,
      thumbnailMediaAspectRatio: page.thumbnailAspectRatio,
      sampleMediaAspectRatio: page.sampleAspectRatio,
      originalMediaAspectRatio: page.originalAspectRatio,
      videoThumbnailMediaAspectRatio: page.isVideo
          ? page.thumbnailAspectRatio
          : null,
      videoMediaAspectRatio: page.isVideo ? page.originalAspectRatio : null,
      artistTagSet: artistTagSet,
      characterTagSet: characterTagSet,
      copyrightTagSet: copyrightTagSet,
      pages: pages,
      pageIndex: pageIndex,
    );
  }

  final Set<String> artistTagSet;
  final Set<String> characterTagSet;
  final Set<String> copyrightTagSet;

  final double? thumbnailMediaAspectRatio;
  final double? sampleMediaAspectRatio;
  final double? originalMediaAspectRatio;
  final double? videoThumbnailMediaAspectRatio;
  final double? videoMediaAspectRatio;

  final List<NozomiPostPage> pages;

  @override
  final int pageIndex;

  @override
  int get pageCount => pages.isEmpty ? 1 : pages.length;

  @override
  NozomiPost pageAt(int index) => switch (index) {
    _ when pages.isEmpty || index == pageIndex => this,
    _ => NozomiPost.fromPages(
      id: id,
      pages: pages,
      pageIndex: index.clamp(0, pages.length - 1),
      tags: tags,
      isTranslated: isTranslated,
      createdAt: createdAt,
      metadata: metadata,
      artistTagSet: artistTagSet,
      characterTagSet: characterTagSet,
      copyrightTagSet: copyrightTagSet,
    ),
  };

  @override
  double? get thumbnailAspectRatio => thumbnailMediaAspectRatio;

  @override
  double? get sampleAspectRatio => sampleMediaAspectRatio;

  @override
  double? get originalAspectRatio => originalMediaAspectRatio;

  @override
  double? get videoThumbnailAspectRatio => videoThumbnailMediaAspectRatio;

  @override
  double? get videoAspectRatio => videoMediaAspectRatio;

  @override
  Set<String>? get artistTags => artistTagSet;

  @override
  Set<String>? get characterTags => characterTagSet;

  @override
  Set<String>? get copyrightTags => copyrightTagSet;

  @override
  List<Object?> get props => [id, pageIndex];
}
