// Package imports:
import 'package:test/test.dart';

// Project imports:
import 'package:boorusama/core/search/selected_tags/search_tag_set.dart';
import 'package:boorusama/core/search/selected_tags/tag_search_item.dart';

void main() {
  group('SearchTagSet', () {
    test('editing a raw query preserves its type and spaces', () {
      const original = TagSearchItem.raw(tag: '(thighhighs ~ pantyhose)');
      const editedQuery = '(thighhighs ~ pantyhose ~ socks)';
      final set = SearchTagSet()..addTag(original);

      set.updateTag(original, original.withQuery(editedQuery));

      expect(
        (isRaw: set.tags.single.isRaw, query: set.rawTagsString),
        (isRaw: true, query: editedQuery),
      );
    });

    test('clone creates an independent copy', () {
      final original = SearchTagSet()
        ..addTag(TagSearchItem.fromString('tag1'))
        ..addTag(TagSearchItem.fromString('-tag2'))
        ..addTag(TagSearchItem.fromString('~tag3'));

      final cloned = original.clone();
      expect(cloned, equals(original));

      cloned.addTag(TagSearchItem.fromString('tag4'));

      expect(original.list, equals(['tag1', '-tag2', '~tag3']));
      expect(cloned.list, equals(['tag1', '-tag2', '~tag3', 'tag4']));
    });

    test('originalTag preserves spaces after round-trip serialization', () {
      final original = SearchTagSet()
        ..addTag(const TagSearchItem.raw(tag: '{1girl ~ blue_hair}'));

      final serialized = original.toString();
      final restored = SearchTagSet.fromString(serialized);

      expect(
        restored.spaceDelimitedOriginalTags,
        equals('{1girl ~ blue_hair}'),
      );
    });
  });

  group('queryAsList', () {
    test('handle null input', () {
      expect(queryAsList(null), equals([]));
    });

    test('parse simple space-delimited tags', () {
      expect(
        queryAsList('tag1 tag2 tag3'),
        equals(['tag1', 'tag2', 'tag3']),
      );
    });

    test('parse JSON array format', () {
      expect(
        queryAsList('["tag1","tag2","tag3"]'),
        equals(['tag1', 'tag2', 'tag3']),
      );
    });

    test('handle whitespace properly', () {
      expect(
        queryAsList('  tag1    tag2  tag3  '),
        equals(['tag1', 'tag2', 'tag3']),
      );
    });

    test('handle malformed JSON input', () {
      expect(
        queryAsList('[not valid json}'),
        equals(['[not', 'valid', 'json}']),
      );
    });

    test('handle empty string', () {
      expect(queryAsList(''), equals([]));
    });

    test('handle JSON array with non-string values', () {
      expect(
        queryAsList('["tag1", 123, "tag2", true]'),
        equals(['tag1', 'tag2']),
      );
    });

    test('handle JSON array with empty strings', () {
      expect(
        queryAsList('["tag1", "", "tag2", "  "]'),
        equals(['tag1', 'tag2']),
      );
    });

    test('handle special characters', () {
      expect(
        queryAsList('tag#1 tag@2 tag%3'),
        equals(['tag#1', 'tag@2', 'tag%3']),
      );
    });

    test('handle nested JSON arrays', () {
      expect(
        queryAsList('["tag1",["tag2","tag3"],"tag4"]'),
        equals(['tag1', 'tag4']), // nested arrays are ignored
      );
    });

    test('handle unicode characters', () {
      expect(
        queryAsList('タグ1 タグ2 タグ3'),
        equals(['タグ1', 'タグ2', 'タグ3']),
      );
    });
  });
}
