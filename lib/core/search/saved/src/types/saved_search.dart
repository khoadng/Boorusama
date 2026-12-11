// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

// Project imports:
import '../../../../tags/favorites/types.dart';
import '../../../options/types.dart';
import '../../../queries/types.dart';
import '../../../selected_tags/types.dart';

class SavedSearchDraft extends Equatable {
  const SavedSearchDraft({
    required this.tags,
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

  final String? name;
  final List<String> tags;
  final SearchOptionValues options;
  final String siteUrl;
  final String booruTypeName;
  final List<String> collections;
  final bool typed;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isValid => tags.any((tag) => tag.trim().isNotEmpty);

  String get query => tags.join(' ');

  bool get isEverywhere => siteUrl.isEmpty;

  String formatQuery(QueryLanguage language) => language.formatQuery(tags);

  String displayTitle(QueryLanguage language) => name ?? formatQuery(language);

  SavedSearchDraft copyWith({
    String? Function()? name,
    List<String>? collections,
  }) => SavedSearchDraft(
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

  factory SavedSearch.fromMap(
    Map<Object?, Object?> map, {
    List<String>? collections,
  }) => SavedSearch(
    id: switch (map['id']) {
      final int id => id.toString(),
      final String id => id,
      _ => '',
    },
    name: switch (map['name']) {
      final String name when name.trim().isNotEmpty => name.trim(),
      _ => null,
    },
    tags: decodeSavedSearchTags(map['tags']),
    options: SearchOptionValues.decode(
      switch (map['options']) {
        final String value => value,
        _ => null,
      },
    ),
    siteUrl: switch (map['site_url']) {
      final String value => value,
      _ => '',
    },
    booruTypeName: switch (map['booru_type_name']) {
      final String value => value,
      _ => '',
    },
    collections:
        collections ??
        switch (map['collections']) {
          final List<Object?> values => values.whereType<String>().toList(),
          _ => const [],
        },
    typed: switch (map['typed']) {
      1 || true => true,
      _ => false,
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
  }) => language.sameSearch(this.tags, tags) && this.options == options;

  bool isSameAs(
    SavedSearchDraft draft, {
    QueryLanguage language = const DefaultQueryLanguage(),
  }) =>
      hasSearch(draft.tags, draft.options, language: language) &&
      siteUrl == draft.siteUrl;

  bool matchesOnSite(
    SavedSearchDraft draft, {
    QueryLanguage language = const DefaultQueryLanguage(),
  }) =>
      hasSearch(draft.tags, draft.options, language: language) &&
      (siteUrl == draft.siteUrl || isEverywhere || draft.isEverywhere);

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

String savedSearchSiteOf(String url) => switch (Uri.tryParse(url)) {
  Uri(:final host, :final hasPort, :final port) when host.isNotEmpty =>
    hasPort ? '$host:$port' : host,
  _ => url.trim(),
};

List<String> decodeSavedSearchTags(Object? value) {
  if (value is! String) return const [];

  try {
    return switch (jsonDecode(value)) {
      final List<Object?> tags => [
        for (final tag in tags.whereType<String>())
          if (tag.trim().isNotEmpty) tag.trim(),
      ],
      _ => const [],
    };
  } on FormatException {
    return const [];
  }
}

DateTime _date(Object? value) => switch (value) {
  final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
  _ => DateTime.now(),
};
