// Package imports:
import 'package:test/test.dart';

// Project imports:
import 'package:boorusama/core/configs/config/types.dart';
import 'package:boorusama/core/downloads/filename/types.dart';
import 'package:boorusama/core/downloads/urls/types.dart';
import 'package:boorusama/core/posts/post/types.dart';
import 'package:boorusama/core/posts/rating/types.dart';
import 'package:boorusama/core/posts/sources/types.dart';
import 'package:boorusama/core/settings/types.dart';

void main() {
  group('DownloadFileNameBuilder', () {
    final builder = DownloadFileNameBuilder<Post>(
      defaultFileNameFormat: kDefaultCustomDownloadFileNameFormat,
      defaultBulkDownloadFileNameFormat: kDefaultCustomDownloadFileNameFormat,
      sampleData: kDanbooruPostSamples,
      tokenHandlers: const [],
    );

    const config = BooruConfigDownload(
      fileNameFormat: null,
      bulkFileNameFormat: null,
      location: null,
    );

    const original = DownloadUrlData.urlOnly(
      'http://127.0.0.1:45869/get_files/file?file_id=42',
      quality: 'original',
    );

    test('uses default bulk format when config has no custom format', () async {
      final post = _TestPost(format: 'jpg');
      final fileName = await builder.generateForBulkDownload(
        Settings.defaultSettings,
        config,
        post,
        media: ResolvedDownloadMedia.fromPost(post, original),
      );

      expect(fileName, '42_01234567.jpg');
    });

    test('uses post format when download url has no extension', () async {
      final post = _TestPost(format: '.png');
      final fileName = await builder.generate(
        Settings.defaultSettings,
        config,
        post,
        media: ResolvedDownloadMedia.fromPost(post, original),
      );

      expect(fileName, '42_01234567.png');
    });

    for (final (url, expected) in [
      ('https://example.org/42.JPG?token=secret', '42_01234567.jpg'),
      ('https://example.org/42.thumbnail', '42_01234567'),
    ]) {
      test('a preview of a video uses its own extension for $url', () async {
        final post = _TestPost(format: 'webm');
        final media = ResolvedDownloadMedia.fromPost(
          post,
          DownloadUrlData.urlOnly(url, quality: 'preview'),
        );
        expect(
          await builder.generate(
            Settings.defaultSettings,
            config,
            post,
            media: media,
          ),
          expected,
        );
        expect(
          await builder.generateForBulkDownload(
            Settings.defaultSettings,
            config,
            post,
            media: media,
          ),
          expected,
        );
      });
    }

    for (final (url, expected) in [
      ('https://example.org/42.png?sig=abc/secret.jpg', '42.png'),
      ('https://example.org/index.php?file=42', 'index.png'),
    ]) {
      test(
        'URL fallback excludes query data and route extensions for $url',
        () async {
          final post = _TestPost(format: 'png');
          final name = await builder.generate(
            Settings.defaultSettings,
            const BooruConfigDownload(
              fileNameFormat: '',
              bulkFileNameFormat: null,
              location: null,
            ),
            post,
            media: ResolvedDownloadMedia.fromPost(
              post,
              DownloadUrlData.urlOnly(url, quality: 'original'),
            ),
          );
          expect(name, expected);
        },
      );
    }
  });
}

class _TestPost extends SimplePost {
  _TestPost({
    required super.format,
  }) : super(
         id: 42,
         thumbnailImageUrl: '',
         sampleImageUrl: '',
         originalImageUrl: '',
         tags: const {},
         rating: Rating.general,
         hasComment: false,
         isTranslated: false,
         hasParentOrChildren: false,
         source: PostSource.none(),
         score: 0,
         duration: 0,
         fileSize: 0,
         hasSound: null,
         height: 100,
         md5: '0123456789abcdef0123456789abcdef',
         videoThumbnailUrl: '',
         videoUrl: '',
         width: 100,
         uploaderId: null,
         metadata: null,
       );
}
