// Package imports:
import 'package:booru_clients/generated.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/tags/metatag/types.dart';

void main() {
  group('booru configs', () {
    for (final config in BooruYamlConfigs.values) {
      if (config.metatags == null) continue;

      test('${config.name} defaults only reference known metatags', () {
        final catalog = MetatagCatalog.fromConfig(config);
        final names = {for (final tag in catalog.metatags) ...tag.names};

        expect(catalog.metatags, isNotEmpty);
        expect(names, containsAll(catalog.defaults));
      });
    }
  });

  test('skips malformed entries and unknown groups', () {
    final catalog = MetatagCatalog.fromYaml({
      'defaults': ['rating', 1, null],
      'groups': {
        'filter': [
          {
            'name': 'rating',
            'free': true,
            'aliases': ['r', 2],
          },
          {'description': 'no name'},
          'oops',
        ],
        'mystery': [
          {'name': 'odd'},
        ],
        'people': 'not a list',
      },
    });

    expect(catalog.defaults, ['rating']);
    expect(catalog.metatags, const [
      Metatag(
        name: 'rating',
        isFree: true,
        group: MetatagGroup.filter,
        aliases: ['r'],
      ),
      Metatag(name: 'odd'),
    ]);
  });

  test('returns an empty catalog when metatags are missing', () {
    expect(MetatagCatalog.fromYaml(null), MetatagCatalog.empty);
  });

  final cases = [
    (
      cheatsheet: 'help/cheatsheet',
      site: 'https://e621.net/',
      expected: 'https://e621.net/help/cheatsheet',
    ),
    (
      cheatsheet: 'help/cheatsheet',
      site: 'https://host.example/booru',
      expected: 'https://host.example/booru/help/cheatsheet',
    ),
    (
      cheatsheet: '/pages/search_syntax',
      site: 'https://derpibooru.org/sub/',
      expected: 'https://derpibooru.org/pages/search_syntax',
    ),
    (
      cheatsheet: 'https://other.example/cheatsheet',
      site: 'https://mirror.example/',
      expected: 'https://other.example/cheatsheet',
    ),
  ];
  for (final c in cases) {
    test('resolves ${c.cheatsheet} on ${c.site} to ${c.expected}', () {
      final catalog = MetatagCatalog.fromYaml({'cheatsheet': c.cheatsheet});

      expect(catalog.cheatsheetFor(c.site), Uri.parse(c.expected));
    });
  }

  test('site override can disable the cheatsheet for that host only', () {
    final catalog = MetatagCatalog.fromYaml(
      {'cheatsheet': 'https://main.example/help'},
      siteCheatsheets: {'idol.example': null},
    );

    expect(catalog.cheatsheetFor('https://idol.example/'), isNull);
    expect(
      catalog.cheatsheetFor('https://chan.example/'),
      Uri.parse('https://main.example/help'),
    );
  });

  test('has no cheatsheet when none is configured', () {
    expect(MetatagCatalog.empty.cheatsheetFor('https://a.example/'), isNull);
  });
}
