// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

// Project imports:
import '../../../../tags/favorites/types.dart';
import '../../../options/types.dart';
import '../../../queries/types.dart';
import '../../../selected_tags/types.dart';

class SavedSearchDraft extends Equatable {
  const SavedSearchDraft({
    required this.tags,
    this.id,
    this.legacy = false,
    this.name,
    this.options = SearchOptionValues.empty,
    this.siteUrl = '',
    this.booruTypeName = '',
    this.collections = const [],
    this.typed = false,
    this.createdAt,
    this.updatedAt,
  });

  factory SavedSearchDraft.fromFavorite(FavoriteTag favorite) =>
      SavedSearchDraft(
        legacy: true,
        tags: switch (favorite.queryType) {
          QueryType.list => favorite.queryAsList(),
          _ => [favorite.name],
        },
        collections: [...?favorite.labels],
        typed:
            favorite.queryType == null &&
            favorite.name.trim().contains(RegExp(r'\s')),
        createdAt: favorite.createdAt,
        updatedAt: favorite.updatedAt,
      );

  factory SavedSearchDraft.fromSearch(SavedSearch search) => SavedSearchDraft(
    id: search.id,
    name: search.name,
    tags: search.tags,
    options: search.options,
    siteUrl: search.siteUrl,
    booruTypeName: search.booruTypeName,
    collections: search.collections,
    typed: search.typed,
    createdAt: search.createdAt,
    updatedAt: search.updatedAt,
  );

  final String? id;
  final bool legacy;
  final String? name;
  final List<String> tags;
  final SearchOptionValues options;
  final String siteUrl;
  final String booruTypeName;
  final List<String> collections;
  final bool typed;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isValid =>
      tags.isNotEmpty &&
      tags.every((tag) => tag.trim().isNotEmpty) &&
      (id == null || isSavedSearchId(id)) &&
      (siteUrl.isEmpty || searchSiteOf(siteUrl) == siteUrl);

  String get query => tags.join(' ');

  bool get isEverywhere => siteUrl.isEmpty;

  String formatQuery(QueryLanguage language) => language.formatQuery(tags);

  String displayTitle(QueryLanguage language) => name ?? formatQuery(language);

  SavedSearchDraft copyWith({
    String? Function()? id,
    String? Function()? name,
    List<String>? collections,
  }) => SavedSearchDraft(
    id: id != null ? id() : this.id,
    legacy: legacy,
    name: name != null ? name() : this.name,
    tags: tags,
    options: options,
    siteUrl: siteUrl,
    booruTypeName: booruTypeName,
    collections: collections ?? this.collections,
    typed: typed,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  @override
  List<Object?> get props => [
    id,
    legacy,
    name,
    tags,
    options,
    siteUrl,
    booruTypeName,
    collections,
    typed,
    createdAt,
    updatedAt,
  ];
}

class SavedSearch extends Equatable {
  const SavedSearch({
    required this.id,
    required this.tags,
    required this.createdAt,
    required this.updatedAt,
    this.name,
    this.options = SearchOptionValues.empty,
    this.siteUrl = '',
    this.booruTypeName = '',
    this.collections = const [],
    this.typed = false,
  });

  factory SavedSearch.fromDraft(SavedSearchDraft draft, {String? id}) {
    if (!draft.isValid) throw const FormatException('Invalid favorite');
    final created = draft.createdAt ?? DateTime.now();
    return SavedSearch(
      id: id ?? draft.id ?? const Uuid().v4(),
      name: switch (draft.name?.trim()) {
        final name? when name.isNotEmpty => name,
        _ => null,
      },
      tags: List.unmodifiable(draft.tags),
      options: draft.options,
      siteUrl: draft.siteUrl,
      booruTypeName: draft.booruTypeName,
      collections: cleanSearchCollections(draft.collections),
      typed: draft.typed,
      createdAt: created,
      updatedAt: draft.updatedAt ?? created,
    );
  }

  factory SavedSearch.fromMap(
    Map<Object?, Object?> map, {
    List<String>? collections,
  }) => SavedSearch(
    id: switch (map['stable_id'] ?? map['id']) {
      final String id when isSavedSearchId(id) => id,
      _ => throw const FormatException('Missing favorite ID'),
    },
    name: switch (map['name']) {
      final String name when name.trim().isNotEmpty => name.trim(),
      null || '' => null,
      _ => throw const FormatException('Invalid favorite name'),
    },
    tags: _decodeTags(map['tags']),
    options: switch (map['options']) {
      final String value => SearchOptionValues.parse(value),
      _ => throw const FormatException('Invalid favorite options'),
    },
    siteUrl: switch (map['site_url']) {
      final String site when site.isEmpty || searchSiteOf(site) == site => site,
      _ => throw const FormatException('Invalid favorite site'),
    },
    booruTypeName: switch (map['booru_type_name']) {
      final String value => value,
      _ => throw const FormatException('Invalid favorite engine'),
    },
    collections: _strings(collections ?? map['collections']),
    typed: switch (map['typed']) {
      1 || true => true,
      0 || false => false,
      _ => throw const FormatException('Invalid favorite input mode'),
    },
    createdAt: _date(map['created_at']),
    updatedAt: _date(map['updated_at']),
  );

  final String id;
  final String? name;
  final List<String> tags;
  final SearchOptionValues options;
  final String siteUrl;
  final String booruTypeName;
  final List<String> collections;
  final bool typed;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get query => tags.join(' ');

  String get title => name ?? query;

  String formatQuery(QueryLanguage language) => language.formatQuery(tags);

  String displayTitle(QueryLanguage language) => name ?? formatQuery(language);

  bool get isEverywhere => siteUrl.isEmpty;

  bool isShownOn(String siteUrl) => isEverywhere || this.siteUrl == siteUrl;

  SearchOptionValues optionsOn(String booruTypeName) =>
      booruTypeName == this.booruTypeName ? options : SearchOptionValues.empty;

  bool hasSearch(
    List<String> tags,
    SearchOptionValues options, {
    QueryLanguage language = const DefaultQueryLanguage(),
    bool typed = false,
  }) {
    List<String> resolve(List<String> terms, bool typed) =>
        typed ? terms.expand(language.parseInput).toList() : terms;

    return this.options == options &&
        language.sameSearch(
          resolve(this.tags, this.typed),
          resolve(tags, typed),
        );
  }

  bool isSameAs(
    SavedSearchDraft draft, {
    QueryLanguage language = const DefaultQueryLanguage(),
  }) =>
      siteUrl == draft.siteUrl &&
      booruTypeName == draft.booruTypeName &&
      hasSearch(
        draft.tags,
        draft.options,
        typed: draft.typed,
        language: language,
      );

  Map<String, Object> toMap() => {
    'id': id,
    'name': ?name,
    'tags': jsonEncode(tags),
    'options': options.encode(),
    'site_url': siteUrl,
    'booru_type_name': booruTypeName,
    'collections': collections,
    'typed': typed,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
  };

  SavedSearch copyWith({
    String? Function()? name,
    List<String>? tags,
    SearchOptionValues? options,
    String? siteUrl,
    String? booruTypeName,
    List<String>? collections,
    DateTime? updatedAt,
  }) => SavedSearch(
    id: id,
    name: name != null ? name() : this.name,
    tags: tags ?? this.tags,
    options: options ?? this.options,
    siteUrl: siteUrl ?? this.siteUrl,
    booruTypeName: booruTypeName ?? this.booruTypeName,
    collections: collections ?? this.collections,
    typed: tags == null || listEquals(tags, this.tags) ? typed : false,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    tags,
    options,
    siteUrl,
    booruTypeName,
    collections,
    typed,
    createdAt,
    updatedAt,
  ];
}

String savedSearchSiteOf(String url) => searchSiteOf(url);

final _validId = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{0,127}$');

bool isSavedSearchId(Object? id) => id is String && _validId.hasMatch(id);

List<String> _decodeTags(Object? value) {
  if (value is! String) throw const FormatException('Missing favorite tags');
  final tags = _strings(jsonDecode(value));
  if (tags.isEmpty) throw const FormatException('Empty favorite tags');
  return tags;
}

List<String> _strings(Object? value) {
  if (value is! List || value.any((s) => s is! String || s.trim().isEmpty)) {
    throw const FormatException('Invalid favorite list');
  }
  return List<String>.unmodifiable(value);
}

DateTime _date(Object? value) => switch (value) {
  final int ms when ms.abs() <= 8640000000000000 =>
    DateTime.fromMillisecondsSinceEpoch(ms),
  _ => throw const FormatException('Invalid favorite date'),
};

List<String> cleanSearchCollections(Iterable<String> names) => {
  for (final name in names)
    if (name.trim().isNotEmpty) name.trim(),
}.toList();
