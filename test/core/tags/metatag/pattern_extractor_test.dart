// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/search/queries/types.dart';
import 'package:boorusama/core/tags/metatag/types.dart';

void main() {
  const metatags = [
    Metatag(name: 'score'),
    Metatag(name: 'filesize'),
    Metatag(name: 'rating'),
  ];

  final suffixed = PatternMetatagExtractor(
    MetatagHighlighter.withSuffixes(
      metatags,
      suffixes: ['.gt', '.gte', '.lt', '.lte'],
    ),
  );
  final separated = PatternMetatagExtractor(
    MetatagHighlighter.withSeparators(
      metatags,
      separators: [':', '=', '<=', '>=', '<', '>'],
    ),
  );

  final cases = [
    (
      style: 'suffix',
      extractor: suffixed,
      query: 'score.gte:100',
      metatag: 'score.gte',
      value: '100',
    ),
    (
      style: 'suffix',
      extractor: suffixed,
      query: '-score:5',
      metatag: 'score',
      value: '5',
    ),
    (
      style: 'separator',
      extractor: separated,
      query: 'filesize>=1mb',
      metatag: 'filesize',
      value: '>=1mb',
    ),
    (
      style: 'separator',
      extractor: separated,
      query: 'rating=safe',
      metatag: 'rating',
      value: 'safe',
    ),
    (
      style: 'separator',
      extractor: separated,
      query: 'filesize:<2mb',
      metatag: 'filesize',
      value: '<2mb',
    ),
  ];
  for (final c in cases) {
    test(
      '${c.style} style splits ${c.query} into ${c.metatag} and ${c.value} '
      'and rebuilds the same query',
      () {
        final parsed = DefaultQueryLanguage(
          metatags: c.extractor,
        ).parseTag(c.query);

        expect(parsed.metatag, c.metatag);
        expect(parsed.display, c.value);
        expect(parsed.raw, c.query);
      },
    );
  }

  final plainCases = [
    (extractor: suffixed, query: 'scorer'),
    (extractor: suffixed, query: 'score.eq:5'),
    (extractor: separated, query: 'blue_sky'),
  ];
  for (final c in plainCases) {
    test('treats ${c.query} as a plain tag', () {
      final parsed = DefaultQueryLanguage(
        metatags: c.extractor,
      ).parseTag(c.query);

      expect(parsed.metatag, isNull);
      expect(parsed.raw, c.query);
    });
  }
}
