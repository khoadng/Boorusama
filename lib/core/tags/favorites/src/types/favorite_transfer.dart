// Package imports:
import 'package:coreutils/coreutils.dart';

// Project imports:
import '../../../../backups/types/types.dart';
import '../../../../backups/utils/data_converter.dart';
import 'favorite_tag.dart';

const kFavoriteTagsBackupVersion = 1;

enum FavoriteExportFormat { everything, namesOnly }

String encodeFavorites(
  List<FavoriteTag> tags, {
  required FavoriteExportFormat format,
  Version? appVersion,
}) => switch (format) {
  FavoriteExportFormat.everything => encodeData(
    version: kFavoriteTagsBackupVersion,
    exportDate: DateTime.now(),
    exportVersion: appVersion,
    payload: [for (final tag in tags) tag.toJson()],
  ),
  FavoriteExportFormat.namesOnly => tags.map((e) => e.name).join(' '),
};

sealed class FavoriteImport {
  const FavoriteImport();

  factory FavoriteImport.parse(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const FavoriteImportEmpty();

    return switch (_tryDecode(trimmed)) {
      final ExportDataPayload payload => FavoriteImportFull(
        _mergeByName(payload.data.map(_parseTag).nonNulls),
      ),
      null => FavoriteImportPlain([
        for (final name in trimmed.split(RegExp(r'\s+')).toSet())
          if (name.length <= 255)
            FavoriteTag(
              name: name,
              createdAt: DateTime.now(),
              updatedAt: null,
              labels: null,
            ),
      ]),
    };
  }

  List<FavoriteTag> get tags => const [];

  int get collectionCount => {
    for (final tag in tags) ...?tag.labels,
  }.length;
}

final class FavoriteImportEmpty extends FavoriteImport {
  const FavoriteImportEmpty();
}

final class FavoriteImportFull extends FavoriteImport {
  const FavoriteImportFull(this.tags);

  @override
  final List<FavoriteTag> tags;
}

final class FavoriteImportPlain extends FavoriteImport {
  const FavoriteImportPlain(this.tags);

  @override
  final List<FavoriteTag> tags;
}

/// Imported tags that are already saved keep their mode and gain the
/// imported collections; nothing is removed.
sealed class FavoriteImportStep {
  const FavoriteImportStep();
}

final class FavoriteImportCreate extends FavoriteImportStep {
  const FavoriteImportCreate(this.tag);

  final FavoriteTag tag;
}

final class FavoriteImportAddLabels extends FavoriteImportStep {
  const FavoriteImportAddLabels(this.tag);

  final FavoriteTag tag;
}

List<FavoriteImportStep> planFavoriteImport(
  List<FavoriteTag> imported,
  List<FavoriteTag> existing,
) {
  final byName = {for (final tag in existing) tag.name: tag};

  return [
    for (final tag in imported)
      switch (byName[tag.name]) {
        null => FavoriteImportCreate(tag),
        final saved => switch ({...?saved.labels, ...?tag.labels}) {
          final labels
              when labels.length > (saved.labels?.toSet().length ?? 0) =>
            FavoriteImportAddLabels(
              saved.copyWith(labels: () => labels.toList()),
            ),
          _ => null,
        },
      },
  ].nonNulls.toList();
}

ExportDataPayload? _tryDecode(String text) {
  if (!text.startsWith('{') && !text.startsWith('[')) return null;
  try {
    return decodeData(data: text);
  } on Exception {
    return null;
  }
}

FavoriteTag? _parseTag(Object? json) {
  if (json is! Map<String, dynamic>) return null;
  try {
    return switch (FavoriteTag.fromJson(json)) {
      final tag when tag.name.trim().isNotEmpty && tag.name.length <= 255 =>
        tag,
      _ => null,
    };
  } on FormatException {
    return null;
  }
}

List<FavoriteTag> _mergeByName(Iterable<FavoriteTag> tags) {
  final merged = <String, FavoriteTag>{};
  for (final tag in tags) {
    merged[tag.name] = switch (merged[tag.name]) {
      null => tag,
      final first => first.copyWith(
        labels: () => {...?first.labels, ...?tag.labels}.toList(),
      ),
    };
  }
  return merged.values.toList();
}
