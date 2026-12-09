// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../foundation/info/package_info.dart';
import '../../search/saved/providers.dart';
import '../../search/saved/types.dart';
import '../../tags/favorites/types.dart';
import '../../tags/favorites/widgets.dart';
import '../types/types.dart';
import '../utils/json_handler.dart';
import '../widgets/backup_restore_tile.dart';
import 'json_source.dart';

class FavoriteTagsBackupSource extends JsonBackupSource<List<SavedSearch>> {
  FavoriteTagsBackupSource(Ref ref)
    : super(
        id: 'favorite_tags',
        priority: 1,
        version: kFavoriteSearchesExportVersion,
        appVersion: ref.read(appVersionProvider),
        dataGetter: () async =>
            (await ref.read(savedSearchRepoProvider.future)).getAll(),
        executor: (searches, _) async {
          await ref
              .read(savedSearchesProvider.notifier)
              .importDrafts(searches.map(SavedSearchDraft.fromSearch).toList());
        },
        handler: _FavoritesHandler(),
        ref: ref,
      );

  @override
  String get displayName => 'Favorites';

  @override
  Widget buildTile(BuildContext context) {
    return DefaultBackupTile(
      source: this,
      title: 'Favorites',
      icon: KurumiIcons.favorite.data,
      customActions: const {
        'export_simple': Text('Export (simple)'),
        'import_simple': Text('Import (simple)'),
      },
      onCustomAction: (context, ref, action) => switch (action) {
        'export_simple' => showFavoriteExport(context, ref),
        'import_simple' => showFavoriteImport(context, ref),
        _ => null,
      },
    );
  }
}

class _FavoritesHandler extends JsonHandler<List<SavedSearch>> {
  @override
  List<SavedSearch> parse(ExportDataPayload metadata) {
    final now = DateTime.now();

    return [
      for (final draft in parseFavoritePayload(metadata))
        SavedSearch(
          id: '',
          name: draft.name,
          tags: draft.tags,
          options: draft.options,
          siteUrl: draft.siteUrl,
          booruTypeName: draft.booruTypeName,
          collections: draft.collections,
          typed: draft.typed,
          createdAt: draft.createdAt ?? now,
          updatedAt: draft.updatedAt ?? draft.createdAt ?? now,
        ),
    ];
  }

  @override
  List<dynamic> encode(List<SavedSearch> data) => encodeFavoritePayload(data);
}
