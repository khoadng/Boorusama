// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:i18n/i18n.dart';

// Project imports:
import '../../../core/downloads/urls/providers.dart';
import '../../../core/downloads/urls/types.dart';
import '../../../core/posts/post/types.dart';
import '../posts/types.dart';

final class PhilomenaDownloadSource implements DownloadSourceProvider {
  const PhilomenaDownloadSource();

  @override
  List<DownloadSource> getDownloadSources(BuildContext context, Post post) {
    if (post case final PhilomenaPost philPost) {
      final rep = philPost.representation;
      return [
        if (rep.thumbTiny.isNotEmpty)
          DownloadSource(
            url: rep.thumbTiny,
            quality: PhilomenaPostQualityType.thumbTiny.stringify(),
            name: 'Thumb Tiny',
          ),
        if (rep.thumbSmall.isNotEmpty)
          DownloadSource(
            url: rep.thumbSmall,
            quality: PhilomenaPostQualityType.thumbSmall.stringify(),
            name: 'Thumb Small',
          ),
        if (rep.thumb.isNotEmpty)
          DownloadSource(
            url: rep.thumb,
            quality: PhilomenaPostQualityType.thumb.stringify(),
            name: 'Thumb',
          ),
        if (rep.small.isNotEmpty)
          DownloadSource(
            url: rep.small,
            quality: PhilomenaPostQualityType.small.stringify(),
            name: 'Small',
          ),
        if (rep.medium.isNotEmpty)
          DownloadSource(
            url: rep.medium,
            quality: PhilomenaPostQualityType.medium.stringify(),
            name: 'Medium',
          ),
        if (rep.tall.isNotEmpty)
          DownloadSource(
            url: rep.tall,
            quality: PhilomenaPostQualityType.tall.stringify(),
            name: 'Tall',
          ),
        if (rep.large.isNotEmpty)
          DownloadSource(
            url: rep.large,
            quality: PhilomenaPostQualityType.large.stringify(),
            name: context.t.settings.download.qualities.large,
          ),
        if (rep.full.isNotEmpty)
          DownloadSource(
            url: rep.full,
            quality: 'original',
            name: context.t.settings.download.qualities.original,
          ),
      ];
    }

    return const DefaultDownloadSource().getDownloadSources(context, post);
  }
}
