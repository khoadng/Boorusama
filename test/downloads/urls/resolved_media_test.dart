// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:booru_clients/anime_pictures.dart' show AnimePicturesClient;
import 'package:booru_clients/e621.dart' as e621;
import 'package:booru_clients/nozomi.dart';
import 'package:booru_clients/zerochan.dart'
    show ZerochanClient, ZerochanDownloadUrls;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

// Project imports:
import 'package:boorusama/boorus/anime-pictures/downloads/file_url_extractor.dart';
import 'package:boorusama/boorus/e621/downloads/providers.dart';
import 'package:boorusama/boorus/e621/posts/parser.dart' as e621_parser;
import 'package:boorusama/boorus/nozomi/posts/parser.dart' as nozomi;
import 'package:boorusama/boorus/zerochan/downloads/file_url_extractor.dart';
import 'package:boorusama/core/boorus/booru/types.dart';
import 'package:boorusama/core/downloads/content_hash.dart';
import 'package:boorusama/core/downloads/sidecar/serialization.dart';
import 'package:boorusama/core/downloads/sidecar/types.dart';
import 'package:boorusama/core/downloads/urls/providers.dart';
import 'package:boorusama/core/downloads/urls/resolve.dart';
import 'package:boorusama/core/downloads/urls/types.dart';
import 'package:boorusama/core/posts/post/types.dart';

class _ZerochanClient extends Mock implements ZerochanClient {}

class _AnimePicturesClient extends Mock implements AnimePicturesClient {}

const _original = 'https://media.example/original.png';
const _sample = 'https://media.example/sample.JPG?token=1#file.png';
const _preview = 'https://media.example/preview.webp';

Post _post({
  String original = _original,
  String sample = _sample,
  String preview = _preview,
  String md5 = '0123456789abcdef0123456789abcdef',
  int size = 1000,
  Map<String, e621.E621VideoInfoDto>? videos,
}) => e621_parser.postDtoToPostNoMetadata(
  e621.PostDto(
    id: 42,
    file: e621.E621FileDto(
      url: original,
      md5: md5,
      ext: videos == null ? 'png' : 'webm',
      size: size,
    ),
    sample: e621.E621SampleDto(
      url: sample,
      alternates: videos == null
          ? null
          : e621.E621AlternatesDto(samples: videos),
    ),
    preview: e621.E621PreviewDto(url: preview),
  ),
)!;

void main() {
  const extractor = UrlInsidePostExtractor();
  final hash = ContentHash.tryParse(
    ContentHashAlgorithm.md5,
    '0123456789abcdef0123456789abcdef',
  )!;

  for (final (site, digest, algorithm) in [
    (BooruType.danbooru, 'ABCDEF01' * 4, 'md5'),
    (BooruType.hybooru, 'a' * 32, 'md5'),
    (BooruType.hybooru, 'a' * 64, 'sha256'),
    (BooruType.hydrus, 'a' * 64, 'sha256'),
    (BooruType.philomena, 'a' * 128, 'sha512'),
    (BooruType.philomena, 'a' * 32, null),
    (BooruType.nozomi, 'a' * 32, null),
    (BooruType.unknown, 'a' * 32, null),
    (BooruType.danbooru, '01234567', null),
    (BooruType.e621, 'g' * 32, null),
  ]) {
    test(
      '${site.name} accepts only full source digests (${digest.length} characters)',
      () async {
        final media = await extractor.resolveDownload(
          post: _post(md5: digest),
          booru: site,
          quality: 'original',
        );
        expect(media!.contentHash?.algorithm.name, algorithm);
        expect(
          media.contentHash?.value,
          algorithm == null ? null : digest.toLowerCase(),
        );
      },
    );
  }

  for (final c in [
    (original: '', sample: _sample, url: _sample, quality: 'sample'),
    (original: ' ', sample: '', url: _preview, quality: 'preview'),
  ]) {
    test(
      'a missing original falls back to ${c.quality} without original metadata',
      () async {
        final post = _post(original: c.original, sample: c.sample);
        final data = await extractor.getDownloadFileUrl(
          post: post,
          quality: 'original',
        );
        final media = ResolvedDownloadMedia.fromPost(
          post,
          data!,
          booru: BooruType.e621,
        );
        expect(media.url, c.url);
        expect(media.quality, c.quality);
        expect(media.fileSize, isNull);
        expect(media.contentHash, isNull);
      },
    );
  }

  test('a sample alias for the original retains its size and hash', () async {
    final post = _post(sample: _original);
    final data = await extractor.getDownloadFileUrl(
      post: post,
      quality: 'sample',
    );
    final media = ResolvedDownloadMedia.fromPost(
      post,
      data!,
      booru: BooruType.e621,
    );
    expect(media.quality, 'original');
    expect(media.fileSize, 1000);
    expect(media.contentHash, hash);
  });

  for (final c in [
    (url: _sample, quality: 'sample', extension: 'jpg'),
    (url: _preview, quality: 'preview', extension: 'webp'),
    (url: 'https://other.example/custom', quality: 'unknown', extension: ''),
  ]) {
    test(
      'a direct URL resolves as ${c.quality} without inheriting original facts',
      () {
        final media = ResolvedDownloadMedia.fromPost(
          _post(),
          DownloadUrlData.urlOnly(c.url),
          booru: BooruType.e621,
        );
        expect(media.quality, c.quality);
        expect(media.extension, c.extension);
        expect(media.fileSize, isNull);
        expect(media.contentHash, isNull);
      },
    );
  }

  for (final quality in ['original', 'sample', 'preview']) {
    test('no available URL yields no download for $quality', () async {
      final post = _post(original: '', sample: '', preview: '');
      expect(
        await extractor.getDownloadFileUrl(post: post, quality: quality),
        isNull,
      );
    });
  }

  test('a dynamic endpoint uses the video format only for the original', () {
    const video = 'https://media.example/index.php?file=42';
    const thumbnail = 'https://media.example/index.php?thumb=42';
    final post = _post(original: video, preview: thumbnail, videos: {});
    final original = ResolvedDownloadMedia.fromPost(
      post,
      const DownloadUrlData.urlOnly(video),
    );
    final preview = ResolvedDownloadMedia.fromPost(
      post,
      const DownloadUrlData.urlOnly(thumbnail),
    );
    expect(original.extension, 'webm');
    expect(original.isVideo, isTrue);
    expect(preview.extension, isEmpty);
    expect(preview.isVideo, isFalse);
  });

  for (final url in [
    'https://cdn.test/movie.MP4?token=abc',
    'https://cdn.test/stream?id=42',
  ]) {
    test('e621 selects video samples served from $url', () async {
      final post = _post(
        videos: {'720p': e621.E621VideoInfoDto(url: url, size: 700)},
      );
      final data = await const E621DownloadFileUrlExtractor()
          .getDownloadFileUrl(
            post: post,
            quality: 'sample',
          );
      final media = ResolvedDownloadMedia.fromPost(post, data!);
      expect(media.url, url);
      expect(media.quality, '720p');
      expect(media.isVideo, isTrue);
      expect(media.fileSize, 700);
      expect(media.extension, url.contains('movie') ? 'mp4' : '');
    });
  }

  for (final c in [
    (requested: 'original', has720: true, actual: '720p', bytes: 700),
    (requested: 'sample', has720: true, actual: '720p', bytes: 700),
    (requested: 'sample', has720: false, actual: '480p', bytes: 400),
    (requested: '480p', has720: true, actual: '480p', bytes: 400),
    (requested: 'preview', has720: true, actual: 'preview', bytes: null),
  ]) {
    test(
      'e621 resolves ${c.requested} as ${c.actual} with the selected file metadata',
      () async {
        final post = _post(
          original: c.requested == 'original'
              ? ''
              : 'https://media.example/video.webm',
          videos: {
            '720p': e621.E621VideoInfoDto(
              url: c.has720 ? '720p.mp4' : '',
              size: 700,
            ),
            '480p': e621.E621VideoInfoDto(url: '480p.mp4', size: 400),
          },
        );
        final data = await const E621DownloadFileUrlExtractor()
            .getDownloadFileUrl(
              post: post,
              quality: c.requested,
            );
        final media = ResolvedDownloadMedia.fromPost(
          post,
          data!,
          booru: BooruType.e621,
        );
        final isVideo = c.actual != 'preview';
        expect(media.url, isVideo ? '${c.actual}.mp4' : _preview);
        expect(media.quality, c.actual);
        expect(media.fileSize, c.bytes);
        expect(media.contentHash, isNull);
        expect(media.isVideo, isVideo);
      },
    );
  }

  test(
    'the selected page uses its own media and the shared site post ID',
    () async {
      final post = nozomi
          .postDtoToPost(
            NozomiPostDto.fromJson({
              'postid': 57,
              'imageurls': [
                {'dataid': 'abc', 'type': 'jpg'},
                {'dataid': 'def', 'type': 'webm', 'is_video': true},
              ],
            }),
            null,
          )
          .pageAt(1);
      final data = await extractor.getDownloadFileUrl(
        post: post,
        quality: 'original',
      );
      final media = ResolvedDownloadMedia.fromPost(post, data!);
      expect(media.pageIndex, 1);
      expect(media.sitePostId, '57');
      expect(media.url, endsWith('/def.webm'));
      expect(media.isVideo, isTrue);
      expect(media.fileSize, isNull);
      final snapshot = SidecarSnapshot.fromPost(
        post,
        format: SidecarFormat.json,
        media: media,
      );
      final persisted = SidecarSnapshot.fromJson(snapshot.toJson());
      final metadata = jsonDecode(encodeMetadataJson(persisted, '57-2.webm'));
      expect(metadata['post']['id'], '57');
      expect(metadata['media']['page_index'], 1);
      expect(metadata['media'], isNot(contains('source_hash')));
    },
  );

  test(
    'Zerochan reports the full file when the requested sample is unavailable',
    () async {
      final client = _ZerochanClient();
      when(() => client.getDownloadUrls(42)).thenAnswer(
        (_) async => const ZerochanDownloadUrls(large: '', full: _original),
      );
      final post = _post();
      final data = await ZerochanDownloadFileUrlExtractor(client: client)
          .getDownloadFileUrl(post: post, quality: 'sample');
      expect(data?.url, _original);
      expect(data?.quality, 'original');
    },
  );

  test('Anime Pictures retains the redirect cookie and resolves the original format', () async {
    final client = _AnimePicturesClient();
    when(() => client.getDownloadUrl(42)).thenAnswer(
      (_) async =>
          (url: 'https://media.example/download?id=42', cookie: 'id=42'),
    );
    final post = _post(size: -1, md5: hash.value);
    final data = await AnimePicturesDownloadFileUrlExtractor(client: client)
        .getDownloadFileUrl(post: post, quality: 'sample');
    final media = ResolvedDownloadMedia.fromPost(
      post,
      data!,
      booru: BooruType.animePictures,
    );
    expect(media.cookie, 'id=42');
    expect(media.quality, 'original');
    expect(media.extension, 'png');
    expect(media.fileSize, isNull);
    final snapshot = SidecarSnapshot.fromPost(
      post,
      format: SidecarFormat.json,
      media: media,
    );
    expect(jsonEncode(snapshot.toJson()), isNot(contains('id=42')));
    final json = encodeMetadataJson(snapshot, 'post.png');
    expect(json, isNot(contains('id=42')));
    expect(jsonDecode(json)['media']['source_hash'], {
      'algorithm': 'md5',
      'value': hash.value,
    });
  });
}
