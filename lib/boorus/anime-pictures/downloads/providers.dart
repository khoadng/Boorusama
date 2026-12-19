// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';

// Project imports:
import '../../../core/configs/config/types.dart';
import '../../../core/downloads/filename/types.dart';
import '../../../core/downloads/urls/types.dart';
import '../../../core/posts/post/types.dart';
import '../tags/providers.dart';

final animePicturesDownloadFilenameGeneratorProvider =
    Provider.family<DownloadFilenameGenerator, BooruConfigAuth>((ref, config) {
      return DownloadFileNameBuilder<Post>(
        defaultFileNameFormat: kDefaultCustomDownloadFileNameFormat,
        defaultBulkDownloadFileNameFormat: kDefaultCustomDownloadFileNameFormat,
        sampleData: kDanbooruPostSamples,
        hasRating: false,
        tokenHandlers: [
          WidthTokenHandler(),
          HeightTokenHandler(),
          AspectRatioTokenHandler(),
        ],
        asyncTokenHandlers: [
          AsyncTokenHandler(
            ClassicTagsTokenResolver(
              tagExtractor: ref.watch(
                animePicturesTagExtractorProvider(config),
              ),
            ),
          ),
        ],
      );
    });

final class AnimePicturesDownloadSource implements DownloadSourceProvider {
  const AnimePicturesDownloadSource();

  @override
  List<DownloadSource> getDownloadSources(BuildContext context, Post post) => [
    if (post.thumbnailImageUrl.isNotEmpty)
      DownloadSource(
        url: post.thumbnailImageUrl,
        quality: 'preview',
        name: context.t.settings.download.qualities.preview,
      ),
    if (post.sampleImageUrl.isNotEmpty)
      DownloadSource(
        url: post.sampleImageUrl,
        quality: 'sample',
        name: context.t.settings.download.qualities.sample,
      ),
    // The listing's originalImageUrl is a preview. The original needs a redirect cookie.
    DownloadSource.original(
      name: context.t.settings.download.qualities.original,
    ),
  ];
}
