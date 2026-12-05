// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../routers/router_page_constant.dart';
import '../pages/favorite_picker_sheet.dart';
import '../pages/favorite_transfer_sheets.dart';
import '../providers/favorite_tags_notifier.dart';
import '../providers/providers.dart';
import '../types/favorite_picker.dart';
import '../types/favorite_tag.dart';
import 'confirm_remove_dialog.dart';

Future<void> showFavoritePicker(
  BuildContext context,
  WidgetRef ref,
  List<FavoriteDraft> drafts, {
  bool editableQuery = false,
}) async {
  if (drafts.isEmpty && !editableQuery) return;

  final favorites = ref.read(favoriteTagsProvider);
  final initial = FavoritePickerState.initial(
    drafts: drafts,
    favorites: favorites,
  );
  final notifier = ref.read(favoriteTagsProvider.notifier);
  final strings = context.t.favorite_tags;

  final result = await _showSheet<FavoritePickerSaved>(
    context,
    builder: (_) => FavoritePickerSheet(
      drafts: drafts,
      favorites: favorites,
      editableQuery: editableQuery,
    ),
  );

  String savedMessage(Set<String> lists) => switch (lists.toList()) {
    [] => strings.saved,
    [final list] => strings.picker.saved_to(list: list),
    final many => strings.picker.saved_to_lists(n: many.length),
  };

  final message = switch (result) {
    null => null,
    FavoritePickerSaved(:final lists, draft: final draft?)
        when initial.isEditing =>
      await notifier
          .saveEdited(drafts.single.name, draft, lists)
          .then((ok) => ok ? savedMessage(lists) : strings.duplicate_error),
    FavoritePickerSaved(:final lists, :final draft) =>
      await notifier
          .saveToLists(
            [?draft, if (draft == null) ...drafts],
            lists,
            replaceLists: initial.isEditing,
          )
          .then((_) => savedMessage(lists)),
  };

  if (message == null || !context.mounted) return;
  _toast(context, message);
}

bool isFavoriteSaved(WidgetRef ref, String name) =>
    ref.read(favoriteTagsProvider).any((e) => e.name == name);

Future<void> addOrRemoveFavorite(
  BuildContext context,
  WidgetRef ref,
  FavoriteDraft draft,
) => isFavoriteSaved(ref, draft.name)
    ? removeFavorite(context, ref, draft.name)
    : showFavoritePicker(context, ref, [draft]);

String favoriteMenuTitle(BuildContext context, WidgetRef ref, String name) =>
    isFavoriteSaved(ref, name)
    ? context.t.favorite_tags.picker.remove
    : context.t.post.detail.add_to_favorites;

Future<void> removeFavorite(
  BuildContext context,
  WidgetRef ref,
  String name,
) async {
  final strings = context.t.favorite_tags;
  final confirmed = await showDialog<bool>(
    context: context,
    routeSettings: const RouteSettings(name: 'remove_favorite_tag'),
    builder: (_) => ConfirmRemoveDialog(
      title: strings.picker.remove,
      description: strings.picker.remove_description(name: name),
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final message = strings.deleted;
  await ref.read(favoriteTagsProvider.notifier).remove(name);
  if (!context.mounted) return;
  _toast(context, message);
}

void _toast(BuildContext context, String message) => Kurumi.showSuccessToast(
  context,
  message,
  duration: KurumiDurations.shortToast,
);

Future<void> showFavoriteExport(BuildContext context, WidgetRef ref) async {
  final favorites = await _loadFavorites(ref);
  if (!context.mounted) return;

  await _showSheet<void>(
    context,
    routeName: 'favorite_tags_export',
    builder: (_) => FavoriteExportSheet(favorites: favorites),
  );
}

Future<void> showFavoriteImport(BuildContext context, WidgetRef ref) async {
  final strings = context.t.favorite_tags.transfer;
  final favorites = await _loadFavorites(ref);
  if (!context.mounted) return;

  final tags = await _showSheet<List<FavoriteTag>>(
    context,
    routeName: RouterPageConstant.favoriteTagsImport,
    builder: (_) => FavoriteImportSheet(favorites: favorites),
  );
  if (tags == null) return;

  final count = await ref
      .read(favoriteTagsProvider.notifier)
      .importFavorites(tags);
  if (count == 0 || !context.mounted) return;
  _toast(context, strings.imported(n: count));
}

Future<List<FavoriteTag>> _loadFavorites(WidgetRef ref) async =>
    (await ref.read(favoriteTagRepoProvider.future)).getAll();

Future<T?> _showSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String routeName = 'favorite_picker',
}) => switch (KurumiScreen.of(context).size) {
  KurumiScreenSize.small => Kurumi.showAppModalBottomSheet<T>(
    context: context,
    routeSettings: RouteSettings(name: routeName),
    resizeToAvoidBottomInset: true,
    enableDrag: false,
    showDragHandle: false,
    builder: builder,
  ),
  _ => showDialog<T>(
    context: context,
    routeSettings: RouteSettings(name: routeName),
    builder: (context) => Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: builder(context),
      ),
    ),
  ),
};
