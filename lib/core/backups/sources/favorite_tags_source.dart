// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../foundation/info/package_info.dart';
import '../../tags/favorites/providers.dart';
import '../../tags/favorites/types.dart';
import '../../tags/favorites/widgets.dart';
import '../utils/json_handler.dart';
import '../widgets/backup_restore_tile.dart';
import 'json_source.dart';

class FavoriteTagsBackupSource extends JsonBackupSource<List<FavoriteTag>> {
  FavoriteTagsBackupSource(Ref ref)
    : super(
        id: 'favorite_tags',
        priority: 1,
        version: kFavoriteTagsBackupVersion,
        appVersion: ref.read(appVersionProvider),
        dataGetter: () async {
          final repo = await ref.read(favoriteTagRepoProvider.future);
          return repo.getAll();
        },
        executor: (tags, _) async {
          final repo = await ref.read(favoriteTagRepoProvider.future);
          await repo.createFrom(tags);
          ref.invalidate(favoriteTagsProvider);
        },
        handler: ListHandler<FavoriteTag>(
          parser: FavoriteTag.fromJson,
          encoder: (tag) => tag.toJson(),
        ),
        ref: ref,
      );

  @override
  String get displayName => 'Favorite tags';

  @override
  Widget buildTile(BuildContext context) {
    return DefaultBackupTile(
      source: this,
      title: 'Favorite tags',
      icon: Symbols.favorite,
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
