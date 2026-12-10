// Package imports:
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../../routers/router_page_constant.dart';
import '../../../../search/options/types.dart';
import '../../../../search/options/widgets.dart';
import '../../../../search/queries/providers.dart';
import '../../../../search/saved/providers.dart';
import '../../../../search/saved/types.dart';
import '../pages/favorite_picker_sheet.dart';
import '../pages/favorite_transfer_sheets.dart';
import '../types/favorite_picker.dart';
import 'confirm_remove_dialog.dart';

SavedSearchDraft favoriteDraftFor(
  BuildContext context,
  WidgetRef ref,
  List<String> tags, {
  SearchOptionsController? options,
}) {
  final config = ref.readConfigAuth;

  return SavedSearchDraft(
    tags: tags,
    options: switch (options) {
      final controller? => ref.readChangedSearchOptions(
        context,
        controller.value,
      ),
      null => SearchOptionValues.empty,
    },
    siteUrl: savedSearchSiteOf(config.url),
    booruTypeName: config.booruType.name,
  );
}

SavedSearch? _findFavorite(WidgetRef ref, SavedSearchDraft draft) {
  final language = ref.read(
    queryLanguageByNameProvider(draft.booruTypeName),
  );

  return ref
      .read(savedSearchesOnSiteProvider)
      .firstWhereOrNull(
        (e) => e.hasSearch(draft.tags, draft.options, language: language),
      );
}

bool isFavoriteSaved(WidgetRef ref, SavedSearchDraft draft) =>
    _findFavorite(ref, draft) != null;

String favoriteMenuTitle(
  BuildContext context,
  WidgetRef ref,
  SavedSearchDraft draft,
) => switch (_findFavorite(ref, draft)) {
  null => context.t.post.detail.add_to_favorites,
  _ => context.t.favorite_tags.picker.remove,
};

Future<void> addOrRemoveFavorite(
  BuildContext context,
  WidgetRef ref,
  SavedSearchDraft draft,
) => switch (_findFavorite(ref, draft)) {
  null => showFavoritePicker(context, ref, FavoritePickerAdd(draft)),
  final saved => removeFavorite(context, ref, saved),
};

Widget favoriteMenuTile(
  BuildContext context,
  WidgetRef ref,
  SavedSearchDraft draft,
) => KurumiContextMenuTile(
  title: favoriteMenuTitle(context, ref, draft),
  onTap: () => addOrRemoveFavorite(context, ref, draft),
);

Future<void> showFavoriteEditor(
  BuildContext context,
  WidgetRef ref, {
  SavedSearch? search,
}) {
  final config = ref.readConfigAuth;
  final language = ref.read(
    queryLanguageByNameProvider(search?.booruTypeName ?? ''),
  );

  return showFavoritePicker(
    context,
    ref,
    FavoritePickerEdit(
      search: search,
      site: savedSearchSiteOf(config.url),
      booruTypeName: config.booruType.name,
      language: language,
    ),
  );
}

Future<void> showFavoritePicker(
  BuildContext context,
  WidgetRef ref,
  FavoritePickerSubject subject,
) async {
  final notifier = ref.read(savedSearchesProvider.notifier);
  final strings = context.t.favorite_tags;
  final searches = await ref.read(savedSearchesProvider.future);
  if (!context.mounted) return;

  final result = await _showSheet<FavoritePickerSaved>(
    context,
    builder: (_) => FavoritePickerSheet(
      subject: subject,
      searches: searches,
    ),
  );

  String savedMessage(Set<String> lists) => switch (lists.toList()) {
    [] => strings.saved,
    [final list] => strings.picker.saved_to(list: list),
    final many => strings.picker.saved_to_lists(n: many.length),
  };

  final saved = switch ((subject, result)) {
    (_, null) => null,
    (FavoritePickerAdd(:final draft), final saved?) =>
      await notifier.saveDraft(saved.toDraft(draft)).then((_) => saved),
    (final FavoritePickerEdit edit, final saved?) => await _saveEdit(
      notifier,
      edit,
      saved,
    ),
  };

  if (saved == null || !context.mounted) return;
  _toast(context, savedMessage(saved.collections));
}

Future<FavoritePickerSaved?> _saveEdit(
  SavedSearchesNotifier notifier,
  FavoritePickerEdit edit,
  FavoritePickerSaved saved,
) async {
  switch (edit.search) {
    case final search?:
      final updated = saved.applyTo(search, edit);
      if (updated == null) return null;
      await notifier.save(updated);
    case null:
      final draft = saved.toNewDraft(edit);
      if (draft == null) return null;
      await notifier.addOrMerge(draft);
  }

  return saved;
}

Future<void> removeFavorite(
  BuildContext context,
  WidgetRef ref,
  SavedSearch search,
) async {
  final strings = context.t.favorite_tags;
  final language = ref.read(
    queryLanguageByNameProvider(search.booruTypeName),
  );
  final confirmed = await showDialog<bool>(
    context: context,
    routeSettings: const RouteSettings(name: 'remove_favorite_tag'),
    builder: (_) => ConfirmRemoveDialog(
      title: strings.picker.remove,
      description: strings.picker.remove_description(
        name: search.displayTitle(language),
      ),
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final message = strings.deleted;
  await ref.read(savedSearchesProvider.notifier).remove(search);
  if (!context.mounted) return;
  _toast(context, message);
}

void _toast(BuildContext context, String message) => Kurumi.showSuccessToast(
  context,
  message,
  duration: KurumiDurations.shortToast,
);

Future<void> showFavoriteExport(BuildContext context, WidgetRef ref) async {
  final favorites = await ref.read(savedSearchesProvider.future);
  if (!context.mounted) return;

  await _showSheet<void>(
    context,
    routeName: 'favorite_tags_export',
    builder: (_) => FavoriteExportSheet(favorites: favorites),
  );
}

Future<void> showFavoriteImport(BuildContext context, WidgetRef ref) async {
  final strings = context.t.favorite_tags.transfer;
  final favorites = await ref.read(savedSearchesProvider.future);
  if (!context.mounted) return;

  final drafts = await _showSheet<List<SavedSearchDraft>>(
    context,
    routeName: RouterPageConstant.favoriteTagsImport,
    builder: (_) => FavoriteImportSheet(favorites: favorites),
  );
  if (drafts == null) return;

  final count = await ref
      .read(savedSearchesProvider.notifier)
      .importDrafts(drafts);
  if (count == 0 || !context.mounted) return;
  _toast(context, strings.imported(n: count));
}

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
