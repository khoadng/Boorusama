// Package imports:
import 'package:collection/collection.dart';
import 'package:coreutils/coreutils.dart';

// Project imports:
import '../../../../backups/types/types.dart';
import '../../../../backups/utils/data_converter.dart';
import '../../../../search/options/types.dart';
import '../../../../search/saved/types.dart';
import 'favorite_tag.dart';

const kFavoriteTagsBackupVersion = 1;
const kFavoriteSearchesExportVersion = 2;

enum FavoriteExportFormat { everything, namesOnly }

String encodeFavorites(
  List<SavedSearch> searches, {
  required FavoriteExportFormat format,
  Version? appVersion,
}) => switch (format) {
  FavoriteExportFormat.everything => encodeData(
    version: kFavoriteSearchesExportVersion,
    exportDate: DateTime.now(),
    exportVersion: appVersion,
    payload: encodeFavoritePayload(searches),
  ),
  FavoriteExportFormat.namesOnly => {
    for (final search in searches) ...search.tags,
  }.join(' '),
};

List<Map<String, Object>> encodeFavoritePayload(List<SavedSearch> searches) => [
  for (final search in searches) _encodeSearch(search),
];

List<SavedSearchDraft> parseFavoritePayload(ExportDataPayload payload) =>
    _merge(
      payload.data
          .map(
            (item) => switch (payload.version) {
              >= kFavoriteSearchesExportVersion => _parseSearch(item),
              _ => _parseFavoriteTag(item),
            },
          )
          .nonNulls,
    );

Map<String, Object> _encodeSearch(SavedSearch search) => {
  'name': search.query,
  'labels': search.collections,
  'queryType': switch (search.tags) {
    [final tag] when search.typed || !tag.contains(RegExp(r'\s')) => 'null',
    _ => 'simple',
  },
  'typed': search.typed,
  'displayName': ?search.name,
  'tags': search.tags,
  'options': search.options.encode(),
  'siteUrl': search.siteUrl,
  'booruTypeName': search.booruTypeName,
  'collections': search.collections,
  'createdAt': search.createdAt.toIso8601String(),
  'updatedAt': search.updatedAt.toIso8601String(),
};

sealed class FavoriteImport {
  const FavoriteImport();

  factory FavoriteImport.parse(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const FavoriteImportEmpty();

    return switch (_tryDecode(trimmed)) {
      final ExportDataPayload payload => FavoriteImportFull(
        parseFavoritePayload(payload),
      ),
      null => FavoriteImportPlain([
        for (final name in trimmed.split(RegExp(r'\s+')).toSet())
          if (name.length <= 255) SavedSearchDraft(tags: [name]),
      ]),
    };
  }

  List<SavedSearchDraft> get drafts => const [];

  int get collectionCount => {
    for (final draft in drafts) ...draft.collections,
  }.length;
}

final class FavoriteImportEmpty extends FavoriteImport {
  const FavoriteImportEmpty();
}

final class FavoriteImportFull extends FavoriteImport {
  const FavoriteImportFull(this.drafts);

  @override
  final List<SavedSearchDraft> drafts;
}

final class FavoriteImportPlain extends FavoriteImport {
  const FavoriteImportPlain(this.drafts);

  @override
  final List<SavedSearchDraft> drafts;
}

ExportDataPayload? _tryDecode(String text) {
  if (!text.startsWith('{') && !text.startsWith('[')) return null;
  try {
    return decodeData(data: text);
  } on Exception {
    return null;
  }
}

SavedSearchDraft? _parseSearch(Object? json) {
  if (json is! Map<String, dynamic>) return null;

  final draft = SavedSearchDraft(
    name: switch (json['displayName']) {
      final String name when name.trim().isNotEmpty => name.trim(),
      _ => null,
    },
    tags: switch (json['tags']) {
      final List<dynamic> tags => [
        for (final tag in tags.whereType<String>())
          if (tag.trim().isNotEmpty) tag.trim(),
      ],
      _ => const [],
    },
    options: SearchOptionValues.decode(
      switch (json['options']) {
        final String options => options,
        _ => null,
      },
    ),
    siteUrl: switch (json['siteUrl']) {
      final String site => site,
      _ => '',
    },
    booruTypeName: switch (json['booruTypeName']) {
      final String type => type,
      _ => '',
    },
    collections: _strings(json['collections']),
    typed: json['typed'] == true,
    createdAt: _date(json['createdAt']),
    updatedAt: _date(json['updatedAt']),
  );

  return draft.isValid ? draft : null;
}

SavedSearchDraft? _parseFavoriteTag(Object? json) {
  if (json is! Map<String, dynamic>) return null;
  try {
    return switch (FavoriteTag.fromJson(json)) {
      final tag when tag.name.trim().isNotEmpty && tag.name.length <= 255 =>
        SavedSearchDraft.fromFavorite(tag),
      _ => null,
    };
  } on FormatException {
    return null;
  }
}

List<String> _strings(Object? value) => switch (value) {
  final List<dynamic> values => [
    for (final value in values.whereType<String>())
      if (value.trim().isNotEmpty) value.trim(),
  ],
  _ => const [],
};

List<SavedSearchDraft> _merge(Iterable<SavedSearchDraft> drafts) {
  final merged = <SavedSearchDraft>[];
  for (final draft in drafts) {
    final index = merged.indexWhere((e) => _sameSearch(e, draft));
    if (index == -1) {
      merged.add(draft);
    } else {
      final first = merged[index];
      merged[index] = first.copyWith(
        collections: {...first.collections, ...draft.collections}.toList(),
      );
    }
  }
  return merged;
}

bool _sameSearch(SavedSearchDraft a, SavedSearchDraft b) =>
    const ListEquality<String>().equals(a.tags, b.tags) &&
    a.options == b.options &&
    a.siteUrl == b.siteUrl;

DateTime? _date(Object? value) => switch (value) {
  final String date => DateTime.tryParse(date),
  _ => null,
};
