// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../foundation/platform.dart';
import '../../../../cache/providers.dart';
import '../../../../configs/config/providers.dart';
import '../../../../router.dart';
import '../../../../tags/favorites/types.dart';
import '../../../../tags/favorites/widgets.dart';
import '../../../../themes/colors/providers.dart';
import '../../../landing/landing.dart';
import '../../../options/types.dart';
import '../../../queries/providers.dart';
import '../../../saved/providers.dart';
import '../../../saved/types.dart';
import 'constants.dart';

class FavoriteTagsSection extends ConsumerWidget {
  const FavoriteTagsSection({
    required this.selectedLabel,
    required this.onTagTap,
    super.key,
  });

  final String selectedLabel;
  final void Function(SavedSearch search, SearchOptionValues options)? onTagTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(savedSearchesProvider).hasError) {
      return const FavoriteStorageError();
    }
    final notifier = ref.watch(
      miscDataProvider(kSearchSelectedFavoriteTagLabelKey).notifier,
    );

    return Padding(
      padding: const EdgeInsets.only(
        left: 8,
        right: 8,
        bottom: 8,
      ),
      child: FavoriteTagsFilterScope(
        searches: ref.watch(savedSearchesOnSiteProvider),
        initialValue: selectedLabel,
        sortType: FavoriteTagsSortType.nameAZ,
        builder: (_, tags, labels, selected) => OptionTagsArenaNoEdit(
          title: context.t.favorite_tags.favorites,
          titleTrailing: labels.isEmpty && selected.isEmpty
              ? null
              : FavoriteTagLabelSelectorField(
                  selected: selected,
                  labels: labels,
                  onSelect: (value) {
                    ref.landingFolds.unfold(LandingSection.favorites);
                    notifier.put(value);
                  },
                ),
          children: _buildFavoriteTags(ref, tags),
        ),
      ),
    );
  }

  List<Widget> _buildFavoriteTags(
    WidgetRef ref,
    List<SavedSearch> searches,
  ) => [
    for (final search in searches)
      _FavoritePill(
        search: search,
        onTap: (options) => onTagTap?.call(search, options),
      ),
    if (searches.isEmpty) const ImportTagButton(),
  ];
}

class _FavoritePill extends ConsumerWidget {
  const _FavoritePill({required this.search, required this.onTap});

  final SavedSearch search;
  final ValueChanged<SearchOptionValues> onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(
      queryLanguageByNameProvider(search.booruTypeName),
    );
    final colors = ref
        .watch(booruChipColorsProvider)
        .fromColor(Kurumi.themeOf(context).colorScheme.onSurface);
    final foreground = colors?.foregroundColor;
    final muted = foreground?.withValues(alpha: 0.6);
    final options = search.optionsOn(ref.watchConfigAuth.booruType.name);
    final changes = ref.watchOptionChanges(context, options);

    return KurumiMaterialRawChip(
      visualDensity: VisualDensity.compact,
      onPressed: () => onTap(options),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              search.displayTitle(language),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: foreground),
            ),
          ),
          if (changes.isNotEmpty) ...[
            const SizedBox(width: 6),
            KurumiIcon(KurumiIcons.options, size: 14, color: muted),
            if (search.name == null) ...[
              const SizedBox(width: 4),
              Text(
                changes.join(' · '),
                maxLines: 1,
                softWrap: false,
                style: TextStyle(color: muted),
              ),
            ],
          ],
        ],
      ),
      backgroundColor: colors?.backgroundColor,
      side: colors != null ? BorderSide(color: colors.borderColor) : null,
    );
  }
}

class OptionTagsArenaNoEdit extends ConsumerWidget {
  const OptionTagsArenaNoEdit({
    required this.title,
    required this.children,
    super.key,
    this.titleTrailing,
  });

  final String title;
  final Widget? titleTrailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folded = ref.watchFolded(LandingSection.favorites);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                LandingSectionTitle(
                  section: LandingSection.favorites,
                  title: title,
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(32, 32),
                    shape: const CircleBorder(),
                    backgroundColor: Kurumi.themeOf(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                  ),
                  onPressed: () => ref.router.push('/favorite_tags'),
                  child: KurumiIcon(
                    KurumiIcons.settings,
                    size: 16,
                    color: Kurumi.themeOf(context).colorScheme.onSurfaceVariant,
                    filled: true,
                  ),
                ),
              ],
            ),
            Flexible(
              child: titleTrailing ?? const SizedBox.shrink(),
            ),
          ],
        ),
        if (!folded) ...[
          const SizedBox(height: 2),
          Wrap(
            spacing: 4,
            runSpacing: ref.watch(appPlatformProvider).isDesktop ? 4 : 0,
            children: children,
          ),
        ],
      ],
    );
  }
}

class ImportTagButton extends ConsumerWidget {
  const ImportTagButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FilledButton(
      style: FilledButton.styleFrom(shape: const StadiumBorder()),
      onPressed: () => showFavoriteImport(context, ref),
      child: Text(context.t.settings.backup_and_restore.import),
    );
  }
}
