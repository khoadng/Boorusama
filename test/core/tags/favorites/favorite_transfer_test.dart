// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/search/selected_tags/types.dart';
import 'package:boorusama/core/tags/favorites/types.dart';

FavoriteTag _tag(String name, {List<String>? labels, QueryType? type}) =>
    FavoriteTag(
      name: name,
      createdAt: DateTime(2026),
      updatedAt: null,
      labels: labels,
      queryType: type,
    );

void main() {
  test('an everything export reads back with raw queries and collections', () {
    final text = encodeFavorites([
      _tag('cat', labels: ['animals']),
      _tag(
        'rating:general order:score',
        labels: ['daily'],
        type: QueryType.simple,
      ),
    ], format: FavoriteExportFormat.everything);

    final parsed = FavoriteImport.parse(text);

    expect(parsed, isA<FavoriteImportFull>());
    expect(
      parsed.tags.map((t) => '${t.name} ${t.labels} ${t.queryType}'),
      [
        'cat [animals] null',
        'rating:general order:score [daily] simple',
      ],
    );
  });

  final cases = [
    (
      name: 'blank text',
      input: '  \n',
      kind: FavoriteImportEmpty,
      names: <String>[],
    ),
    (
      name: 'a tag list',
      input: 'cat  dog\ncat',
      kind: FavoriteImportPlain,
      names: ['cat', 'dog'],
    ),
    (
      name: 'text that only looks like JSON',
      input: '{cat dog',
      kind: FavoriteImportPlain,
      names: ['{cat', 'dog'],
    ),
    (
      name: 'a legacy backup list',
      input: '[{"name":"cat","createdAt":"2026-01-01"}]',
      kind: FavoriteImportFull,
      names: ['cat'],
    ),
    (
      name: 'a backup with broken entries',
      input: '{"version":1,"data":[{"name":""},{"name":3},"x",{"name":"cat"},{"name":"dog","createdAt":"bad"}]}',
      kind: FavoriteImportFull,
      names: ['cat', 'dog'],
    ),
  ];
  for (final c in cases) {
    test('reads ${c.name} as ${c.kind} with ${c.names}', () {
      final parsed = FavoriteImport.parse(c.input);

      expect(parsed.runtimeType, c.kind);
      expect(parsed.tags.map((t) => t.name), c.names);
    });
  }

  test('importing never removes collections or changes a saved mode', () {
    final steps = planFavoriteImport(
      [
        _tag('cat', labels: ['pets']),
        _tag('dog', labels: ['animals']),
        _tag('fox'),
        _tag('wolf', labels: ['wild'], type: QueryType.simple),
      ],
      [
        _tag('cat', labels: ['animals']),
        _tag('dog', labels: ['animals', 'cute']),
        _tag('wolf', labels: ['animals']),
      ],
    );

    expect(
      steps.map(
        (s) => switch (s) {
          FavoriteImportCreate(:final tag) =>
            'create ${tag.name} ${tag.labels} ${tag.queryType}',
          FavoriteImportAddLabels(:final tag) =>
            'add ${tag.name} ${tag.labels} ${tag.queryType}',
        },
      ),
      [
        'add cat [animals, pets] null',
        'create fox null null',
        'add wolf [animals, wild] null',
      ],
    );
  });
}
