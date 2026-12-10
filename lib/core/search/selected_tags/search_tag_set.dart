// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:equatable/equatable.dart';
import 'package:foundation/foundation.dart';

// Project imports:
import '../histories/types.dart';
import '../queries/types.dart';
import 'query.dart';
import 'tag_search_item.dart';

class SearchTagSet extends Equatable {
  SearchTagSet({this.language = const DefaultQueryLanguage()});

  factory SearchTagSet.empty() => SearchTagSet();

  factory SearchTagSet.fromString(
    String? tags, {
    QueryLanguage language = const DefaultQueryLanguage(),
  }) => SearchTagSet(language: language)..addTexts(queryAsList(tags));

  factory SearchTagSet.fromList(
    List<String>? tags, {
    QueryLanguage language = const DefaultQueryLanguage(),
  }) => SearchTagSet(language: language)..addTexts(tags ?? const []);

  final QueryLanguage language;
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

  void merge(SearchTagSet other) {
    for (final tag in other._tags) {
      addText(tag.originalTag, category: tag.category);
    }
  }

  void addTag(TagSearchItem tag) {
    _tags.add(tag);
  }

  void addText(String text, {String? category}) {
    addTag(TagSearchItem(parsed: language.parseTag(text), category: category));
  }

  void addTexts(List<String> texts) => texts.forEach(addText);

  void addTypedTags(List<String> texts) => texts.forEach(addTypedTag);

  void addTypedTag(String text) => addTexts(language.parseInput(text));

  void removeText(String text) {
    _tags.removeWhere((tag) => tag.originalTag == text);
  }

  void editTag(TagSearchItem tag, String text) {
    final tags = _tags.toList();
    final index = tags.indexOf(tag);
    if (index == -1) return;

    final replacement = tag.isExpression
        ? [
            TagSearchItem(
              parsed: language.parseTag(text),
              category: tag.category,
            ),
          ]
        : [
            for (final raw in language.parseInput(text))
              TagSearchItem(
                parsed: language.parseTag(raw),
                category: tag.category,
              ),
          ];

    tags.replaceRange(index, index + 1, replacement);
    _tags
      ..clear()
      ..addAll(tags);
  }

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
    return SearchTagSet(language: language).._tags.addAll(_tags);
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
