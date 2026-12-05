// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/posts/media_preload/types.dart';

void main() {
  group('DirectionBasedPreloadStrategy', () {
    test('preloads only thumbnail URLs when entry pattern is direct', () {
      final directionHistory = DirectionHistory();
      expect(directionHistory.entryPattern, equals(EntryPattern.direct));

      final strategy = DirectionBasedPreloadStrategy(
        directionHistory: directionHistory,
      );

      PreloadMedia? mediaBuilder(int index) => ImageMedia(
        thumbnailUrl: 'https://test.com/$index/thumb.jpg',
        sampleUrl: 'https://test.com/$index/sample.jpg',
        originalUrl: 'https://test.com/$index/original.jpg',
      );

      final result = strategy.calculatePreload(
        PreloadContext(
          currentPage: 5,
          itemCount: 10,
          mediaBuilder: mediaBuilder,
          activeDownloads: {},
          completedUrls: {},
        ),
      );

      final allUrls = result.allUrls;
      expect(allUrls, isNotEmpty);
      for (final url in allUrls) {
        expect(url, contains('thumb.jpg'));
        expect(url, isNot(contains('sample.jpg')));
        expect(url, isNot(contains('original.jpg')));
      }
    });
  });
}
