// Package imports:
import 'package:coreutils/coreutils.dart';

// Project imports:
import '../../../../backups/types/types.dart';
import '../../../../backups/utils/data_converter.dart';
import '../../../../search/options/types.dart';
import '../../../../search/queries/types.dart';
import '../../../../search/saved/types.dart';
import 'favorite_tag.dart';

const kFavoriteTagsBackupVersion = 1;
const kFavoriteSearchesExportVersion = 3;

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
  for (final search in searches)
    encodeFavoriteRecord(SavedSearchDraft.fromSearch(search)),
];

List<SavedSearchDraft> parseFavoritePayload(ExportDataPayload payload) {
  if (payload.version < kFavoriteTagsBackupVersion ||
      payload.version > kFavoriteSearchesExportVersion) {
    throw const InvalidBackupFormatException();
  }
  final drafts = <SavedSearchDraft>[];
  final ids = <String>{};
  try {
    for (final item in payload.data) {
      if (item is! Map<String, dynamic>) {
        throw const InvalidBackupFormatException();
      }
      final draft = switch (payload.version) {
        kFavoriteTagsBackupVersion => _parseFavoriteTag(item),
        _ => _parseSearch(item, payload.version),
      };
      if (!draft.isValid || (draft.id != null && !ids.add(draft.id!))) {
        throw const InvalidBackupFormatException();
      }
      drafts.add(draft);
    }
  } on FormatException {
    throw const InvalidBackupFormatException();
  }
  return drafts;
}

Map<String, Object> encodeFavoriteRecord(SavedSearchDraft search) {
  final id = search.id;
  final created = search.createdAt;
  final updated = search.updatedAt;
  if (id == null || created == null || updated == null || !search.isValid) {
    throw const InvalidBackupFormatException();
  }
  return {
    'id': id,
    'scope': search.isEverywhere ? 'everywhere' : 'site',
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
    'createdAt': created.toUtc().toIso8601String(),
    'updatedAt': updated.toUtc().toIso8601String(),
  };
}

sealed class FavoriteImport {
  const FavoriteImport();

  factory FavoriteImport.parse(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const FavoriteImportEmpty();

    if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
      try {
        return FavoriteImportFull(
          parseFavoritePayload(decodeData(data: trimmed)),
        );
      } on InvalidBackupFormatException {
        return const FavoriteImportInvalid();
      }
    }

    return FavoriteImportPlain([
      for (final name in trimmed.split(RegExp(r'\s+')).toSet())
        SavedSearchDraft(tags: [name], legacy: true),
    ]);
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

final class FavoriteImportInvalid extends FavoriteImport {
  const FavoriteImportInvalid();
}

SavedSearchDraft _parseSearch(Map<String, dynamic> json, int version) {
  final site = json['siteUrl'];
  final engine = json['booruTypeName'];
  final name = json['displayName'];
  final options = json['options'];
  final typed = json['typed'];
  if (site is! String ||
      (site.isNotEmpty && searchSiteOf(site) != site) ||
      engine is! String ||
      (name != null && name is! String) ||
      options is! String ||
      typed is! bool) {
    throw const InvalidBackupFormatException();
  }

  String? id;
  if (version == 2 && (json.containsKey('id') || json.containsKey('scope'))) {
    throw const InvalidBackupFormatException();
  }
  if (version == kFavoriteSearchesExportVersion) {
    final key = json['id'];
    if (key is! String ||
        !isSavedSearchId(key) ||
        json['createdAt'] is! String ||
        json['updatedAt'] is! String ||
        json['scope'] != (site.isEmpty ? 'everywhere' : 'site')) {
      throw const InvalidBackupFormatException();
    }
    id = key;
  }

  return SavedSearchDraft(
    id: id,
    name: switch (name) {
      final String value when value.trim().isNotEmpty => value.trim(),
      _ => null,
    },
    tags: _strings(json['tags']),
    options: SearchOptionValues.parse(options),
    siteUrl: site,
    booruTypeName: engine,
    collections: _strings(json['collections']),
    typed: typed,
    createdAt: _date(json['createdAt']),
    updatedAt: _date(json['updatedAt']),
  );
}

SavedSearchDraft _parseFavoriteTag(Map<String, dynamic> json) {
  if (json.containsKey('version') ||
      json.containsKey('data') ||
      json.containsKey('id') ||
      json.containsKey('siteUrl') ||
      json.containsKey('scope') ||
      json.containsKey('tags') ||
      json.containsKey('options')) {
    throw const InvalidBackupFormatException();
  }
  if (!const {null, 'null', 'simple', 'list'}.contains(json['queryType'])) {
    throw const InvalidBackupFormatException();
  }
  if (json['labels'] case final labels?) _strings(labels);
  return SavedSearchDraft.fromFavorite(FavoriteTag.fromJson(json));
}

List<String> _strings(Object? values) {
  if (values is! List || values.any((s) => s is! String || s.trim().isEmpty)) {
    throw const InvalidBackupFormatException();
  }
  return values.cast<String>().toList();
}

DateTime? _date(Object? value) => switch (value) {
  null => null,
  final String date => DateTime.parse(date),
  _ => throw const InvalidBackupFormatException(),
};
