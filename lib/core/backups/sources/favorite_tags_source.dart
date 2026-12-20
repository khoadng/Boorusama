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

class FavoriteTagsBackupSource
    extends JsonBackupSource<List<SavedSearchDraft>> {
  FavoriteTagsBackupSource(Ref ref)
    : super(
        id: 'favorite_tags',
        priority: 1,
        version: kFavoriteSearchesExportVersion,
        appVersion: ref.read(appVersionProvider),
        dataGetter: () async {
          final repository = await ref.read(savedSearchRepoProvider.future);
          return (await repository.getAll())
              .map(SavedSearchDraft.fromSearch)
              .toList();
        },
        executor: (searches, _) async {
          await ref.read(savedSearchesProvider.notifier).importDrafts(searches);
        },
        handler: _FavoritesHandler(),
        ref: ref,
      );

  @override
  String get displayName => 'Favorite searches';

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

class _FavoritesHandler extends JsonHandler<List<SavedSearchDraft>> {
  @override
  List<SavedSearchDraft> parse(ExportDataPayload metadata) =>
      parseFavoritePayload(metadata);

  @override
  List<dynamic> encode(List<SavedSearchDraft> data) =>
      data.map(encodeFavoriteRecord).toList();
}
