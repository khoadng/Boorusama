// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';

// Project imports:
import '../../../core/configs/config/types.dart';
import '../../../core/downloads/filename/types.dart';
import '../../../core/downloads/urls/providers.dart';
import '../../../core/downloads/urls/types.dart';
import '../../../core/posts/post/types.dart';
import '../posts/types.dart';

final e621DownloadFilenameGeneratorProvider =
    Provider.family<DownloadFilenameGenerator, BooruConfigAuth>((ref, config) {
      return DownloadFileNameBuilder<E621Post>(
        defaultFileNameFormat: kBoorusamaCustomDownloadFileNameFormat,
        defaultBulkDownloadFileNameFormat:
            kBoorusamaBulkDownloadCustomFileNameFormat,
        sampleData: kE621PostSamples,
        tokenHandlers: [
          WidthTokenHandler(),
          HeightTokenHandler(),
          AspectRatioTokenHandler(),
          TokenHandler('artist', (post, config) => post.artistTags.join(' ')),
          TokenHandler(
            'character',
            (post, config) => post.characterTags.join(' '),
          ),
          TokenHandler(
            'copyright',
            (post, config) => post.copyrightTags.join(' '),
          ),
          TokenHandler('general', (post, config) => post.generalTags.join(' ')),
          TokenHandler('meta', (post, config) => post.metaTags.join(' ')),
          TokenHandler(
            'species',
            (post, config) => post.speciesTags.join(' '),
          ),
          MPixelsTokenHandler(),
        ],
      );
    });

const kE621PostSamples = [
  {
    'id': '123456',
    'artist': 'artist_x_(abc) artist_2',
    'character': 'sonic_the_hedgehog classic_sonic',
    'copyright': 'sonic_the_hedgehog_(comics) sonic_the_hedgehog_(series)',
    'general': 'male solo',
    'meta': 'highres translated',
    'species': 'mammal hedgehog',
    'tags': 'male solo sonic_the_hedgehog classic_sonic sonic_the_hedgehog_(comics) sonic_the_hedgehog_(series) highres translated mammal hedgehog',
    'extension': 'jpg',
    'md5': '9cf364e77f46183e2ebd75de757488e2',
    'width': '2232',
    'height': '1000',
    'aspect_ratio': '0.44776119402985076',
    'mpixels': '2.232356356345635',
    'source': 'https://example.com/filename.jpg',
    'rating': 'general',
    'index': '0',
  },
  {
    'id': '654321',
    'artist': 'artist_3',
    'character': 'classic_sonic',
    'copyright': 'sega',
    'general': 'male solo',
    'meta': 'highres translated',
    'species': 'mammal hedgehog',
    'tags': 'male solo classic_sonic sega highres translated mammal hedgehog',
    'extension': 'png',
    'md5': '2ebd75de757488e29cf364e77f46183e',
    'width': '1334',
    'height': '2232',
    'aspect_ratio': '0.598744769874477',
    'mpixels': '2.976527856856785678',
    'source': 'https://example.com/example_filename.jpg',
    'rating': 'general',
    'index': '1',
  },
];

final class E621DownloadFileUrlExtractor implements DownloadFileUrlExtractor {
  const E621DownloadFileUrlExtractor();

  @override
  Future<DownloadUrlData?> getDownloadFileUrl({
    required Post post,
    required String quality,
  }) async {
    if (post case final E621Post p when p.isVideo && quality != 'preview') {
      DownloadUrlData? variant(E621VideoVariantType type) {
        final video = p.videoVariants[type];
        if (video == null || video.url.trim().isEmpty) return null;
        return DownloadUrlData.urlOnly(
          video.url,
          quality: type.value,
          fileSize: video.size > 0 ? video.size : null,
        );
      }

      if (quality == '480p') return variant(E621VideoVariantType.v480p);
      if (quality == '720p') return variant(E621VideoVariantType.v720p);

      final original = variant(E621VideoVariantType.original);
      if (quality == 'sample' ||
          (original == null && p.originalImageUrl.trim().isEmpty)) {
        final sample =
            variant(E621VideoVariantType.v720p) ??
            variant(E621VideoVariantType.v480p) ??
            variant(E621VideoVariantType.sample);
        if (sample != null) return sample;
      }
      if (original != null) return original;
    }

    return const UrlInsidePostExtractor().getDownloadFileUrl(
      post: post,
      quality: quality,
    );
  }
}

final class E621DownloadSource implements DownloadSourceProvider {
  const E621DownloadSource();

  @override
  List<DownloadSource> getDownloadSources(BuildContext context, Post post) {
    return [
      if (post.thumbnailImageUrl.isNotEmpty)
        DownloadSource(
          url: post.thumbnailImageUrl,
          quality: downloadQualityForUrl(post, post.thumbnailImageUrl),
          name: context.t.settings.download.qualities.preview,
        ),
      if (post.sampleImageUrl.isNotEmpty)
        DownloadSource(
          url: post.sampleImageUrl,
          quality: downloadQualityForUrl(post, post.sampleImageUrl),
          name: context.t.settings.download.qualities.sample,
        ),
      if (post case final E621Post e621Post)
        for (final type in const [
          E621VideoVariantType.v480p,
          E621VideoVariantType.v720p,
        ])
          if (e621Post.videoVariants[type] case final variant?
              when variant.url.isNotEmpty)
            DownloadSource(
              url: variant.url,
              quality: type.value,
              fileSize: variant.size > 0 ? variant.size : null,
              name: type.getLabel(context),
            ),
      if (post.originalImageUrl.isNotEmpty)
        DownloadSource(
          url: post.originalImageUrl,
          quality: 'original',
          name: context.t.settings.download.qualities.original,
        ),
    ];
  }
}
