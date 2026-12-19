// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:booru_clients/anime_pictures.dart' as anime;
import 'package:booru_clients/danbooru.dart' as danbooru;
import 'package:booru_clients/e621.dart' as e621;
import 'package:flutter_test/flutter_test.dart';
import 'package:i18n/i18n.dart';
import 'package:mocktail/mocktail.dart';

// Project imports:
import 'package:boorusama/boorus/anime-pictures/downloads/file_url_extractor.dart';
import 'package:boorusama/boorus/anime-pictures/downloads/providers.dart';
import 'package:boorusama/boorus/anime-pictures/posts/parser.dart';
import 'package:boorusama/boorus/danbooru/posts/post/providers.dart' as dan;
import 'package:boorusama/boorus/e621/downloads/providers.dart';
import 'package:boorusama/boorus/e621/posts/parser.dart' as e621_parser;
import 'package:boorusama/core/boorus/booru/types.dart';
import 'package:boorusama/core/downloads/urls/resolve.dart';

class _AnimePicturesClient extends Mock implements anime.AnimePicturesClient {}

void main() {
  testWidgets(
    'only the authenticated Anime Pictures original receives the file size and hash',
    (tester) async {
      final context = await _menuContext(tester);
      final post = dtoToAnimePicturesPost(
        const anime.PostDto(
          id: 42,
          mediumPreview: 'https://example.test/medium.jpg',
          bigPreview: 'https://example.test/big.jpg',
          size: 4096,
          md5: '0123456789abcdef0123456789abcdef',
        ),
      );
      final client = _AnimePicturesClient();
      const original = 'https://example.test/full.png';
      when(() => client.getDownloadUrl(42)).thenAnswer(
        (_) async => (url: original, cookie: 'id=42'),
      );
      final extractor = AnimePicturesDownloadFileUrlExtractor(client: client);
      final choices = const AnimePicturesDownloadSource().getDownloadSources(
        context,
        post,
      );
      final media = [
        for (final source in choices)
          await extractor.resolveDownload(
            post: post,
            booru: BooruType.animePictures,
            quality: 'sample',
            source: source,
          ),
      ];
      expect(
        media.map(
          (m) => (m?.url, m?.quality, m?.fileSize, m?.contentHash?.value),
        ),
        [
          (post.thumbnailImageUrl, 'preview', null, null),
          (post.sampleImageUrl, 'sample', null, null),
          (original, 'original', post.fileSize, post.md5),
        ],
      );
      expect(media.last?.cookie, 'id=42');
    },
  );

  testWidgets('missing Danbooru sizes retain the preview quality', (
    tester,
  ) async {
    final context = await _menuContext(tester);
    final post = dan.postDtoToPostNoMetadata(
      danbooru.PostDto.fromJson({
        'id': 1,
        'preview_file_url': 'https://example.test/preview.jpg',
        'media_asset': {
          'variants': [
            {'type': '360x360', 'url': 'https://example.test/360.jpg'},
          ],
        },
      }),
    );

    final choices = const dan.DanbooruDownloadSource().getDownloadSources(
      context,
      post,
    );
    expect(
      choices.map((choice) => (choice.url, choice.quality)),
      [
        (post.thumbnailImageUrl, 'preview'),
        (post.thumbnailImageUrl, 'preview'),
        ('https://example.test/360.jpg', '360x360'),
        (post.thumbnailImageUrl, 'preview'),
      ],
    );
  });

  testWidgets(
    'e621 video choices carry their own file sizes and skip missing URLs',
    (tester) async {
      final context = await _menuContext(tester);
      final post = e621_parser.postDtoToPostNoMetadata(
        e621.PostDto.fromJson({
          'file': {'url': 'https://example.test/video.webm', 'size': 4096},
          'sample': {
            'alternates': {
              'samples': {
                '480p': {'size': 1024},
                '720p': {'url': 'https://example.test/720.mp4', 'size': 2048},
              },
            },
          },
        }),
      )!;

      final choices = const E621DownloadSource().getDownloadSources(
        context,
        post,
      );
      expect(
        choices.map((choice) => (choice.url, choice.quality, choice.fileSize)),
        [
          (post.originalImageUrl, 'original', null),
          ('https://example.test/720.mp4', '720p', 2048),
          (post.originalImageUrl, 'original', null),
        ],
      );
    },
  );
}

Future<BuildContext> _menuContext(WidgetTester tester) async {
  await tester.pumpWidget(const BooruLocalization(child: SizedBox.shrink()));
  return tester.element(find.byType(SizedBox));
}
