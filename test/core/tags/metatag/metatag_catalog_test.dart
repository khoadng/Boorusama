// Package imports:
import 'package:booru_clients/generated.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/tags/metatag/types.dart';
import 'package:boorusama/core/tags/metatag/widgets.dart';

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

      test('${config.name} value entries are all understood', () {
        final catalog = MetatagCatalog.fromConfig(config);
        final groups = switch (config.metatags?['groups']) {
          final Map groups => groups.values,
          _ => const [],
        };
        final declared = {
          for (final group in groups)
            if (group is List)
              for (final item in group)
                if (item case {'name': final String name, 'value': _}) name,
        };

        expect(
          {
            for (final tag in catalog.metatags)
              if (tag.value != null) tag.name,
          },
          declared,
        );
      });
    }
  });

  test('skips malformed entries and unknown groups', () {
    final catalog = MetatagCatalog.fromYaml(const {
      'tag-limit': true,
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

  final freeCases = [
    (tagLimit: true, expected: ['score', 'rating']),
    (tagLimit: false, expected: <String>[]),
  ];
  for (final c in freeCases) {
    test(
      'lists ${c.expected} as free when tag-limit is ${c.tagLimit}, '
      'defaults first',
      () {
        final catalog = MetatagCatalog.fromYaml({
          'tag-limit': c.tagLimit,
          'defaults': const ['score', 'user'],
          'groups': const {
            'filter': [
              {'name': 'rating', 'free': true},
              {'name': 'score', 'free': true},
              {'name': 'user'},
            ],
          },
        });

        expect(freeMetatagNames(catalog), c.expected);
        expect(
          catalog.metatags.where((tag) => tag.isFree).map((tag) => tag.name),
          unorderedEquals(c.expected),
        );
      },
    );
  }

  test('returns an empty catalog when metatags are missing', () {
    expect(MetatagCatalog.fromYaml(null), MetatagCatalog.empty);
  });

  final cases = [
    (
      cheatsheet: 'help/cheatsheet',
      site: 'https://a.example/',
      expected: 'https://a.example/help/cheatsheet',
    ),
    (
      cheatsheet: 'help/cheatsheet',
      site: 'https://host.example/booru',
      expected: 'https://host.example/booru/help/cheatsheet',
    ),
    (
      cheatsheet: '/pages/search_syntax',
      site: 'https://b.example/sub/',
      expected: 'https://b.example/pages/search_syntax',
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
      const {'cheatsheet': 'https://main.example/help'},
      siteCheatsheets: const {'idol.example': null},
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
