// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:equatable/equatable.dart';
import 'package:foundation/foundation.dart';

// Project imports:
import '../../tags/favorites/types.dart';
import '../../tags/metatag/types.dart';
import '../histories/types.dart';
import 'query.dart';
import 'tag_search_item.dart';

class SearchTagSet extends Equatable {
  SearchTagSet({
    this.metatagExtractor,
    this.tagsContainSpaces = false,
  });

  factory SearchTagSet.empty() => SearchTagSet();

  factory SearchTagSet.fromString(
    String? tags, {
    MetatagExtractor? metatagExtractor,
  }) {
    final tagSet = SearchTagSet(
      metatagExtractor: metatagExtractor,
    );

    for (final tag in queryAsList(tags)) {
      tagSet.addTag(TagSearchItem.fromString(tag, extractor: metatagExtractor));
    }

    return tagSet;
  }

  factory SearchTagSet.fromList(
    List<String>? tags, {
    MetatagExtractor? metatagExtractor,
  }) {
    final tagItems = (tags ?? [])
        .map(
          (tag) => TagSearchItem.fromString(tag, extractor: metatagExtractor),
        )
        .toList();
    final tagSet = SearchTagSet(
      metatagExtractor: metatagExtractor,
    )..addTags(tagItems);

    return tagSet;
  }

  final MetatagExtractor? metatagExtractor;
  final bool tagsContainSpaces;
  final Set<TagSearchItem> _tags = {};

  List<TagSearchItem> get tags => _tags.toList();
  List<String> get rawTags => _tags.toRawStringList();
  String get rawTagsString => _tags.toRawString();

  List<String> get list => _tags.map((e) => e.originalTag).toList();
  String get spaceDelimitedOriginalTags => list.join(' ');

  void addTagFromSearchHistory(SearchHistory history) {
    final texts = switch (history.queryType) {
      QueryType.list => history.queryAsList(),
      _ => [history.query],
    };

    texts.forEach(addText);
  }

  void addTagFromFavTag(FavoriteTag tag) {
    switch (tag.queryType) {
      case QueryType.simple:
        addText(tag.name);
      case _:
        addTypedTag(tag.name);
    }
  }

  void merge(SearchTagSet other) {
    for (final tag in other._tags) {
      addTag(_itemFor(tag.originalTag, category: tag.category));
    }
  }

  void addTag(TagSearchItem tag) {
    _tags.add(tag);
  }

  void addText(String text) {
    addTag(_itemFor(text));
  }

  void addTypedTag(String text) {
    addText(typedTagText(text, tagsContainSpaces: tagsContainSpaces));
  }

  void editTag(TagSearchItem tag, String text) {
    final isSingleTag = !tag.isFreeText && !tag.originalTag.contains(' ');

    updateTag(
      tag,
      _itemFor(
        isSingleTag
            ? typedTagText(text, tagsContainSpaces: tagsContainSpaces)
            : text,
        category: tag.category,
      ),
    );
  }

  TagSearchItem _itemFor(String text, {String? category}) =>
      !tagsContainSpaces && text.contains(' ')
      ? TagSearchItem.freeText(tag: text)
      : TagSearchItem.fromString(
          text,
          extractor: metatagExtractor,
          category: category,
        );

  void addTags(List<TagSearchItem> tags) {
    _tags.addAll(tags);
  }

  void removeTag(TagSearchItem tag) {
    _tags.remove(tag);
  }

  void updateTag(TagSearchItem oldTag, TagSearchItem newTag) {
    final tags = _tags.toList();
    final index = tags.indexOf(oldTag);
    if (index != -1) {
      tags[index] = newTag;
    }
    _tags
      ..clear()
      ..addAll(tags);
  }

  void clear() {
    _tags.clear();
  }

  SearchTagSet clone() {
    final tagSet = SearchTagSet(
      metatagExtractor: metatagExtractor,
      tagsContainSpaces: tagsContainSpaces,
    );
    tagSet._tags.addAll(_tags);
    return tagSet;
  }

  bool get isEmpty => toString().isEmpty;

  @override
  String toString() {
    final value = jsonEncode(list);

    return switch (value) {
      '' => '',
      '[]' => '',
      '[""]' => '',
      _ => value,
    };
  }

  @override
  List<Object?> get props => [toString()];
}

String typedTagText(String text, {required bool tagsContainSpaces}) =>
    tagsContainSpaces ? text : text.trim().replaceAll(' ', '_');

List<String> queryAsList(String? query) {
  if (query == null) return [];

  final json = tryDecodeJson<List?>(query).getOrElse((_) => null);

  if (json != null) {
    try {
      return [
        for (final tag in json)
          if (tag is String) tag.trim(),
      ].where((tag) => tag.isNotEmpty).toList();
    } catch (e) {
      return query
          .trim()
          .split(RegExp(r'\s+'))
          .where((s) => s.isNotEmpty)
          .toList();
    }
  } else {
    return query
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
  }
}

extension TagSearchItemX on Iterable<TagSearchItem> {
  String toRawString() => map((e) => e.toString()).join(' ');
  List<String> toRawStringList() => map((e) => e.toString()).toList();
}
