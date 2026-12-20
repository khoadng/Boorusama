// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/cupertino.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../providers/folded_favorite_groups_notifier.dart';
import '../../../../../core/widgets/widgets.dart';
import '../../../../../foundation/clipboard.dart';
import '../../../../configs/config/providers.dart';
import '../../../../search/saved/providers.dart';
import '../../../../search/saved/types.dart';
import '../../../../search/search/routes.dart';
import '../../../../search/search/widgets.dart';
import '../../../../search/queries/providers.dart';
import '../../../../search/selected_tags/types.dart';
import '../providers/local_providers.dart';
import '../types/favorite_search_filter.dart';
import '../types/favorite_tag_group_type.dart';
import '../types/favorite_tags_sort_type.dart';
import '../widgets/favorite_options.dart';
import '../widgets/favorite_tag_actions.dart';
import '../widgets/favorite_tag_label_chip.dart';
import '../widgets/favorite_tags_filter_scope.dart';
import 'favorite_tag_labels_page.dart';

const kFavoriteTagsSelectedLabelKey = 'favorite_tags_selected_label';

class FavoriteTagsPage extends ConsumerStatefulWidget {
  const FavoriteTagsPage({super.key});

  @override
  ConsumerState<FavoriteTagsPage> createState() => _FavoriteTagsPageState();
}

class _FavoriteTagsPageState extends ConsumerState<FavoriteTagsPage> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final favorites = ref.watch(savedSearchesProvider);
    if (favorites.hasError || !favorites.hasValue) {
      return Scaffold(
        appBar: AppBar(title: Text(context.t.favorite_tags.title)),
        body: Center(
          child: favorites.hasError
              ? const SingleChildScrollView(child: FavoriteStorageError())
              : const CircularProgressIndicator(),
        ),
      );
    }
    final allTags = favorites.requireValue;
    final siteFilter = ref.watch(selectedFavoriteSiteFilterProvider);
    final searches = switch (siteFilter) {
      FavoriteSiteFilter.thisSite => ref.watch(savedSearchesOnSiteProvider),
      FavoriteSiteFilter.allSites => allTags,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t.favorite_tags.title),
        actions: [
          Tooltip(
            message: context.t.favorite_tags.manage_labels,
            child: TextButton(
              onPressed: () => _goToLabelsPage(context),
              child: Text(context.t.favorite_tags.labels.title),
            ),
          ),
          KurumiPopupMenuButton(
            items: [
              KurumiPopupMenuItem(
                title: Text(context.t.settings.backup_and_restore.import),
                icon: const KurumiIcon(KurumiIcons.upload),
                onTap: () => showFavoriteImport(context, ref),
              ),
              if (searches.isNotEmpty)
                KurumiPopupMenuItem(
                  title: Text(context.t.settings.backup_and_restore.export),
                  icon: const KurumiIcon(KurumiIcons.download),
                  onTap: () => showFavoriteExport(
                    context,
                    ref,
                    thisSiteOnly: siteFilter == FavoriteSiteFilter.thisSite,
                  ),
                ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddSheet(context, ref),
        tooltip: context.t.favorite_tags.add_favorite,
        child: const KurumiIcon(KurumiIcons.add),
      ),
      body: FavoriteTagsFilterScope(
        searches: searches,
        initialValue: ref.watch(selectedFavoriteTagLabelProvider),
        sortType: ref.watch(selectedFavoriteTagsSortTypeProvider),
        filterQuery: _query.text,
        builder: (context, tags, labels, selectedLabel) => SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SearchAndFilterControls(
                    labels: labels,
                    selectedLabel: selectedLabel,
                    siteFilter: siteFilter,
                    groupType: ref.watch(
                      selectedFavoriteTagGroupTypeProvider,
                    ),
                    sortType: ref.watch(selectedFavoriteTagsSortTypeProvider),
                    query: _query,
                    onQueryChanged: (_) => setState(() {}),
                    onLabelSelected: (value) => ref
                        .read(selectedFavoriteTagLabelProvider.notifier)
                        .select(value),
                    onSiteFilterSelected: (value) => ref
                        .read(selectedFavoriteSiteFilterProvider.notifier)
                        .select(value),
                    onGroupSelected: (value) => ref
                        .read(selectedFavoriteTagGroupTypeProvider.notifier)
                        .select(value),
                    onSortSelected: (value) => ref
                        .read(selectedFavoriteTagsSortTypeProvider.notifier)
                        .select(value),
                  ),
                  Expanded(
                    child: tags.isEmpty
                        ? _EmptyFavoriteTagsView(
                            hasFavorites: allTags.isNotEmpty,
                          )
                        : _FavoriteTagsList(
                            tags: tags,
                            groupType: ref.watch(
                              selectedFavoriteTagGroupTypeProvider,
                            ),
                            selectedLabel: selectedLabel,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _goToLabelsPage(BuildContext context) async {
    final label = await Navigator.of(context).push<String>(
      CupertinoPageRoute<String>(
        settings: const RouteSettings(name: 'favorite_tag_labels'),
        builder: (context) => const FavoriteTagLabelsPage(),
      ),
    );
    if (label == null || !mounted) return;
    setState(_query.clear);
    final onSite = ref.read(savedSearchesOnSiteProvider);
    if (!onSite.any((search) => search.collections.contains(label))) {
      await ref
          .read(selectedFavoriteSiteFilterProvider.notifier)
          .select(FavoriteSiteFilter.allSites);
      if (!mounted) return;
    }
    if (ref.read(foldedFavoriteGroupsProvider).contains(label)) {
      await ref.read(foldedFavoriteGroupsProvider.notifier).toggle(label);
      if (!mounted) return;
    }
    await ref.read(selectedFavoriteTagLabelProvider.notifier).select(label);
  }

  void _showAddSheet(BuildContext context, WidgetRef ref) =>
      showFavoriteEditor(context, ref);
}

class _SearchAndFilterControls extends StatelessWidget {
  const _SearchAndFilterControls({
    required this.labels,
    required this.selectedLabel,
    required this.siteFilter,
    required this.groupType,
    required this.sortType,
    required this.query,
    required this.onQueryChanged,
    required this.onLabelSelected,
    required this.onSiteFilterSelected,
    required this.onGroupSelected,
    required this.onSortSelected,
  });

  final List<String> labels;
  final String selectedLabel;
  final FavoriteSiteFilter siteFilter;
  final FavoriteTagGroupType groupType;
  final FavoriteTagsSortType sortType;
  final TextEditingController query;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onLabelSelected;
  final ValueChanged<FavoriteSiteFilter> onSiteFilterSelected;
  final ValueChanged<FavoriteTagGroupType> onGroupSelected;
  final ValueChanged<FavoriteTagsSortType> onSortSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final filterButtonBorder = BorderSide(
      color: colorScheme.outlineVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: BooruSearchBar(
            controller: query,
            hintText: context.t.favorite_tags.search_hint,
            leading: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: KurumiIcon(KurumiIcons.search),
            ),
            onChanged: onQueryChanged,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                KurumiOptionDropDownButton<FavoriteSiteFilter>(
                  value: siteFilter,
                  backgroundColor: siteFilter != FavoriteSiteFilter.thisSite
                      ? colorScheme.primary.withValues(alpha: 0.14)
                      : Colors.transparent,
                  borderSide: filterButtonBorder,
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  arrowSize: 18,
                  arrowSpacing: 6,
                  selectedItemFlexible: false,
                  showSelectedCheckmark: true,
                  selectedItemBuilder: (filter) => Text(
                    _siteLabel(filter, context),
                    maxLines: 1,
                    style: Kurumi.themeOf(context).textTheme.bodyMedium,
                  ),
                  onChanged: (value) {
                    if (value != null) onSiteFilterSelected(value);
                  },
                  items: [
                    for (final filter in FavoriteSiteFilter.values)
                      DropdownMenuItem(
                        value: filter,
                        child: Text(_siteLabel(filter, context)),
                      ),
                  ],
                ),
                const SizedBox(width: 8),
                KurumiOptionDropDownButton<String>(
                  value: selectedLabel,
                  backgroundColor: selectedLabel.isNotEmpty
                      ? colorScheme.primary.withValues(alpha: 0.14)
                      : Colors.transparent,
                  borderSide: filterButtonBorder,
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  arrowSize: 18,
                  arrowSpacing: 6,
                  selectedItemFlexible: false,
                  selectedItemBuilder: (label) => ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.widthOf(context) * 0.6,
                    ),
                    child: Text(
                      label.isEmpty
                          ? context.t.favorite_tags.filter.any_label
                          : label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Kurumi.themeOf(context).textTheme.bodyMedium,
                    ),
                  ),
                  onPressed: () => _showLabelPicker(context),
                  onChanged: (_) {},
                  items: [
                    DropdownMenuItem(
                      value: selectedLabel,
                      child: Text(
                        selectedLabel.isEmpty
                            ? context.t.favorite_tags.filter.any_label
                            : selectedLabel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                KurumiOptionDropDownButton<FavoriteTagGroupType>(
                  value: groupType,
                  backgroundColor: groupType != FavoriteTagGroupType.none
                      ? colorScheme.primary.withValues(alpha: 0.14)
                      : Colors.transparent,
                  borderSide: filterButtonBorder,
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  arrowSize: 18,
                  arrowSpacing: 6,
                  selectedItemFlexible: false,
                  showSelectedCheckmark: true,
                  selectedItemBuilder: (type) => Text(
                    _groupLabel(type, context),
                    maxLines: 1,
                    style: Kurumi.themeOf(context).textTheme.bodyMedium,
                  ),
                  onChanged: (value) {
                    if (value != null) onGroupSelected(value);
                  },
                  items: [
                    for (final type in FavoriteTagGroupType.values)
                      DropdownMenuItem(
                        value: type,
                        child: Text(_groupLabel(type, context)),
                      ),
                  ],
                ),
                const SizedBox(width: 8),
                KurumiOptionDropDownButton<FavoriteTagsSortType>(
                  value: sortType,
                  backgroundColor:
                      sortType != FavoriteTagsSortType.recentlyAdded
                      ? colorScheme.primary.withValues(alpha: 0.14)
                      : Colors.transparent,
                  borderSide: filterButtonBorder,
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  arrowSize: 18,
                  arrowSpacing: 6,
                  selectedItemFlexible: false,
                  showSelectedCheckmark: true,
                  selectedItemBuilder: (type) => Text(
                    _sortLabel(type, context),
                    maxLines: 1,
                    style: Kurumi.themeOf(context).textTheme.bodyMedium,
                  ),
                  onChanged: (value) {
                    if (value != null) onSortSelected(value);
                  },
                  items: [
                    for (final type in FavoriteTagsSortType.values)
                      DropdownMenuItem(
                        value: type,
                        child: Text(_sortLabel(type, context)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _sortLabel(FavoriteTagsSortType type, BuildContext context) =>
      switch (type) {
        FavoriteTagsSortType.recentlyAdded => context.t.sort.recently_added,
        FavoriteTagsSortType.recentlyUpdated => context.t.sort.recently_updated,
        FavoriteTagsSortType.nameAZ => context.t.sort.name_asc,
        FavoriteTagsSortType.nameZA => context.t.sort.name_desc,
      };

  String _siteLabel(FavoriteSiteFilter filter, BuildContext context) =>
      switch (filter) {
        FavoriteSiteFilter.thisSite => context.t.favorite_tags.filter.this_site,
        FavoriteSiteFilter.allSites => context.t.favorite_tags.filter.all_sites,
      };

  String _groupLabel(FavoriteTagGroupType type, BuildContext context) =>
      switch (type) {
        FavoriteTagGroupType.none => context.t.favorite_tags.filter.no_group,
        FavoriteTagGroupType.label => context.t.favorite_tags.filter.by_label,
      };

  Future<void> _showLabelPicker(BuildContext context) async {
    final label = await showOptionSearchableSheet<String>(
      context,
      title: context.t.favorite_tags.filter.label_picker_title,
      items: ['', ...labels],
      optionValueBuilder: (label) =>
          label.isEmpty ? context.t.favorite_tags.filter.any_label : label,
    );
    if (label != null) onLabelSelected(label);
  }
}

class _FavoriteTagsList extends ConsumerWidget {
  const _FavoriteTagsList({
    required this.tags,
    required this.groupType,
    required this.selectedLabel,
  });

  final List<SavedSearch> tags;
  final FavoriteTagGroupType groupType;
  final String selectedLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dividerColor = Kurumi.themeOf(
      context,
    ).colorScheme.outlineVariant.withValues(alpha: 0.4);

    if (groupType == FavoriteTagGroupType.none) {
      return ListView.separated(
        padding: const EdgeInsets.only(top: 8, bottom: 88),
        itemCount: tags.length,
        itemBuilder: (context, index) => _FavoriteTagTile(tag: tags[index]),
        separatorBuilder: (context, index) => Divider(
          height: 1,
          thickness: 1,
          color: dividerColor,
        ),
      );
    }

    final groups = _groupByLabel(tags, selectedLabel: selectedLabel);

    return ListView(
      padding: const EdgeInsets.only(top: 4, bottom: 88),
      children: [
        for (final entry in groups.entries)
          _FavoriteTagGroup(
            label: entry.key,
            tags: entry.value,
            dividerColor: dividerColor,
          ),
      ],
    );
  }

  Map<String, List<SavedSearch>> _groupByLabel(
    List<SavedSearch> tags, {
    required String selectedLabel,
  }) {
    if (selectedLabel.isNotEmpty) {
      return {selectedLabel: tags};
    }

    final groups = <String, List<SavedSearch>>{};
    for (final tag in tags) {
      final labels = tag.collections.toSet();
      if (labels.isEmpty) {
        groups.putIfAbsent('', () => []).add(tag);
        continue;
      }

      for (final label in labels) {
        groups.putIfAbsent(label, () => []).add(tag);
      }
    }

    final sortedLabels = groups.keys.where((label) => label.isNotEmpty).toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return {
      for (final label in sortedLabels) label: groups[label]!,
      if (groups.containsKey('')) '': groups['']!,
    };
  }
}

class _FavoriteTagGroup extends ConsumerWidget {
  const _FavoriteTagGroup({
    required this.label,
    required this.tags,
    required this.dividerColor,
  });

  final String label;
  final List<SavedSearch> tags;
  final Color dividerColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Kurumi.themeOf(context);
    final colorScheme = theme.colorScheme;
    final folded = ref.watch(
      foldedFavoriteGroupsProvider.select((groups) => groups.contains(label)),
    );
    final headerStyle = theme.textTheme.labelMedium?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () =>
                ref.read(foldedFavoriteGroupsProvider.notifier).toggle(label),
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  KurumiIcon(
                    folded ? KurumiIcons.chevronRight : KurumiIcons.expand,
                    size: 20,
                    color: colorScheme.outline,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      switch (label) {
                        '' => context.t.favorite_tags.unlabelled,
                        _ => label,
                      }.toUpperCase(),
                      style: headerStyle?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text('${tags.length}', style: headerStyle),
                  ),
                ],
              ),
            ),
          ),
          if (!folded) ...[
            Material(
              color: colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var index = 0; index < tags.length; index++) ...[
                    if (index > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: 16,
                        endIndent: 16,
                        color: dividerColor,
                      ),
                    _FavoriteTagTile(
                      tag: tags[index],
                      showLabels: false,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _FavoriteTagTile extends ConsumerWidget {
  const _FavoriteTagTile({required this.tag, this.showLabels = true});

  final SavedSearch tag;
  final bool showLabels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigAuth;
    final language = ref.watch(queryLanguageByNameProvider(tag.booruTypeName));
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final mutedStyle = TextStyle(color: colorScheme.hintColor);
    final changes = ref.watchFavoriteOptionChanges(context, tag);
    final onThisSite = tag.isShownOn(savedSearchSiteOf(config.url));
    final details = [
      if (tag.name != null)
        Text(
          tag.formatQuery(language),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: mutedStyle,
        ),
      if (changes.isNotEmpty)
        Row(
          spacing: 4,
          children: [
            KurumiIcon(
              KurumiIcons.options,
              size: 14,
              color: colorScheme.hintColor,
            ),
            Flexible(
              child: Text(
                changes.join(' · '),
                style: mutedStyle.copyWith(fontSize: 12),
              ),
            ),
          ],
        ),
      if (showLabels && tag.collections.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final label in tag.collections)
                FavoriteTagLabelChip(label: label),
            ],
          ),
        ),
    ];

    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 16, right: 4),
        minVerticalPadding: 10,
        title: Text(
          tag.displayTitle(language),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: onThisSite
            ? () {
                final activeLanguage = ref.read(queryLanguageProvider(config));
                goToSearchPage(
                  ref,
                  tags: switch (tag.typed) {
                    true => SearchTagSet(
                      language: activeLanguage,
                    )..addTypedTags(tag.tags),
                    false => SearchTagSet(
                      language: activeLanguage,
                    )..addTexts(tag.tags),
                  },
                  options: tag.optionsOn(config.booruType.name),
                );
              }
            : null,
        subtitle: details.isEmpty
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: details,
              ),
        trailing: KurumiPopupMenuButton(
          items: [
            KurumiPopupMenuItem(
              title: Text(context.t.generic.action.edit),
              icon: const KurumiIcon(KurumiIcons.edit),
              onTap: () => showFavoriteEditor(context, ref, search: tag),
            ),
            KurumiPopupMenuItem(
              title: Text(context.t.favorite_tags.copy_exact_value),
              icon: const KurumiIcon(KurumiIcons.copy),
              onTap: () => AppClipboard.copyWithDefaultToast(
                context,
                tag.formatQuery(language),
              ),
            ),
            KurumiPopupMenuItem(
              title: Text(context.t.generic.action.delete),
              icon: const KurumiIcon(KurumiIcons.delete),
              onTap: () => _delete(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(savedSearchesProvider.notifier);
    final success = await runFavoriteAction(
      context,
      () => notifier.remove(tag),
    );
    if (!success || !context.mounted) return;

    var restored = false;
    Kurumi.showSimpleSnackBar(
      context: context,
      content: Text(context.t.favorite_tags.deleted),
      action: SnackBarAction(
        label: context.t.favorite_tags.undo,
        textColor: Theme.of(context).colorScheme.onInverseSurface,
        onPressed: () {
          if (restored) return;
          restored = true;
          runFavoriteAction(context, () => notifier.restore(tag));
        },
      ),
    );
  }
}

class _EmptyFavoriteTagsView extends StatelessWidget {
  const _EmptyFavoriteTagsView({required this.hasFavorites});

  final bool hasFavorites;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          hasFavorites
              ? context.t.favorite_tags.filtered_empty
              : context.t.favorite_tags.empty,
          textAlign: TextAlign.center,
          style: Kurumi.themeOf(context).textTheme.bodyLarge?.copyWith(
            color: Kurumi.themeOf(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
