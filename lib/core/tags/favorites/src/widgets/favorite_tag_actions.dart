// Package imports:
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

List<SavedSearch> _matchingFavorites(WidgetRef ref, SavedSearchDraft draft) {
  final language = ref.read(queryLanguageByNameProvider(draft.booruTypeName));
  final local = <SavedSearch>[];
  final global = <SavedSearch>[];
  for (final saved in ref.read(savedSearchesOnSiteProvider)) {
    if (!saved.hasSearch(draft.tags, draft.options, language: language)) {
      continue;
    }
    if (saved.isEverywhere) {
      global.add(saved);
    } else if (saved.booruTypeName.isEmpty ||
        saved.booruTypeName == draft.booruTypeName) {
      local.add(saved);
    }
  }
  return [...local, ...global];
}

bool isFavoriteSaved(WidgetRef ref, SavedSearchDraft draft) =>
    _matchingFavorites(ref, draft).isNotEmpty;

String favoriteMenuTitle(
  BuildContext context,
  WidgetRef ref,
  SavedSearchDraft draft,
) => isFavoriteSaved(ref, draft)
    ? context.t.favorite_tags.picker.remove
    : context.t.post.detail.add_to_favorites;

Future<void> addOrRemoveFavorite(
  BuildContext context,
  WidgetRef ref,
  SavedSearchDraft draft,
) async {
  final matches = _matchingFavorites(ref, draft);
  if (matches.isEmpty) {
    return showFavoritePicker(context, ref, FavoritePickerAdd(draft));
  }
  final selected =
      matches.singleOrNull ??
      await showDialog<SavedSearch>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(context.t.favorite_tags.picker.remove),
          children: [
            for (final match in matches)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, match),
                child: Text(
                  [
                    match.title,
                    if (match.isEverywhere)
                      context.t.favorite_tags.everywhere
                    else
                      match.siteUrl,
                    ...match.collections,
                  ].join(' · '),
                ),
              ),
          ],
        ),
      );
  if (selected == null || !context.mounted) return;
  await removeFavorite(context, ref, selected);
}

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
  final searches = await _loadFavorites(context, ref);
  if (searches == null || !context.mounted) return;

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

  if (result == null || !context.mounted) return;
  final saved = await _tryFavoriteAction(
    context,
    () async => switch ((subject, result)) {
      (FavoritePickerAdd(:final draft), final saved) =>
        await notifier.saveDraft(saved.toDraft(draft)).then((_) => saved),
      (final FavoritePickerEdit edit, final saved) => await _saveEdit(
        notifier,
        edit,
        saved,
      ),
    },
  );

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
      await notifier.save(updated, original: search);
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
  final success = await runFavoriteAction(
    context,
    () => ref.read(savedSearchesProvider.notifier).remove(search),
  );
  if (!success || !context.mounted) return;
  _toast(context, message);
}

void _toast(BuildContext context, String message) => Kurumi.showSuccessToast(
  context,
  message,
  duration: KurumiDurations.shortToast,
);

Future<void> showFavoriteExport(
  BuildContext context,
  WidgetRef ref, {
  bool thisSiteOnly = false,
}) async {
  final favorites = await _loadFavorites(context, ref);
  if (favorites == null || !context.mounted) return;
  final site = savedSearchSiteOf(ref.readConfigAuth.url);
  final selected = thisSiteOnly
      ? favorites.where((e) => e.isShownOn(site)).toList()
      : favorites;

  await _showSheet<void>(
    context,
    routeName: 'favorite_tags_export',
    builder: (_) =>
        FavoriteExportSheet(favorites: selected, thisSiteOnly: thisSiteOnly),
  );
}

Future<void> showFavoriteImport(BuildContext context, WidgetRef ref) async {
  final strings = context.t.favorite_tags.transfer;
  final favorites = await _loadFavorites(context, ref);
  if (favorites == null || !context.mounted) return;

  final drafts = await _showSheet<List<SavedSearchDraft>>(
    context,
    routeName: RouterPageConstant.favoriteTagsImport,
    builder: (_) => FavoriteImportSheet(favorites: favorites),
  );
  if (drafts == null || !context.mounted) return;

  final result = await _tryFavoriteAction(
    context,
    () => ref.read(savedSearchesProvider.notifier).importWithReport(drafts),
  );
  if (result == null || !context.mounted) return;
  final count = result.inserted + result.updated;
  _toast(
    context,
    [
      if (count > 0) strings.imported(n: count) else strings.already_saved,
      if (result.conflicts > 0) strings.kept_both(n: result.conflicts),
    ].join(' · '),
  );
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

Future<List<SavedSearch>?> _loadFavorites(
  BuildContext context,
  WidgetRef ref,
) => _tryFavoriteAction(
  context,
  () => ref.read(savedSearchesProvider.future),
  unavailable: true,
);

Future<bool> runFavoriteAction(
  BuildContext context,
  Future<void> Function() action,
) async =>
    await _tryFavoriteAction(context, () async {
      await action();
      return true;
    }) ??
    false;

Future<T?> _tryFavoriteAction<T>(
  BuildContext context,
  Future<T> Function() action, {
  bool unavailable = false,
}) async {
  try {
    return await action();
  } on Exception catch (error) {
    if (context.mounted) {
      final messages = context.t.favorite_tags;
      Kurumi.showErrorToast(
        context,
        switch (error) {
          SavedSearchChanged() => messages.changed,
          _ when unavailable => messages.unavailable,
          _ => messages.save_failed,
        },
      );
    }
    return null;
  }
}

class FavoriteStorageError extends ConsumerWidget {
  const FavoriteStorageError({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recovery =
        ref.watch(savedSearchesProvider).error is SavedSearchRecoveryRequired;
    final notifier = ref.read(savedSearchesProvider.notifier);
    final messages = context.t.favorite_tags;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(recovery ? messages.recovery : messages.unavailable),
          Wrap(
            children: [
              TextButton(
                onPressed: notifier.retry,
                child: Text(context.t.generic.action.retry),
              ),
              if (recovery)
                for (final fromLegacy in [true, false])
                  TextButton(
                    onPressed: () => runFavoriteAction(
                      context,
                      () => notifier.recover(fromLegacy: fromLegacy),
                    ),
                    child: Text(
                      fromLegacy
                          ? messages.recover_original
                          : messages.start_empty,
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
