// Package imports:
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../../foundation/platform.dart';
import '../../../../cache/providers.dart';
import '../../../../router.dart';
import '../../../../tags/favorites/types.dart';
import '../../../../tags/favorites/widgets.dart';
import '../../../../themes/colors/providers.dart';
import '../../../landing/landing.dart';
import '../../../selected_tags/types.dart';
import 'constants.dart';

class FavoriteTagsSection extends ConsumerWidget {
  const FavoriteTagsSection({
    required this.selectedLabel,
    required this.onTagTap,
    super.key,
  });

  final String selectedLabel;
  final ValueChanged<FavoriteTag>? onTagTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    List<FavoriteTag> tags,
  ) {
    return [
      ...tags.mapIndexed((index, tag) {
        final colors = ref
            .watch(booruChipColorsProvider)
            .fromColor(
              Kurumi.themeOf(ref.context).colorScheme.onSurface,
            );

        return KurumiMaterialRawChip(
          visualDensity: VisualDensity.compact,
          onPressed: () => onTagTap?.call(tag),
          avatar: tag.queryType == QueryType.simple
              ? Icon(
                  Symbols.code,
                  size: 16,
                  color: colors?.foregroundColor,
                )
              : null,
          label: Text(
            tag.name,
            style: TextStyle(
              color: colors?.foregroundColor,
            ),
          ),
          backgroundColor: colors?.backgroundColor,
          side: colors != null
              ? BorderSide(
                  color: colors.borderColor,
                )
              : null,
          deleteIcon: Icon(
            Symbols.close,
            size: 18,
            color: colors?.foregroundColor,
          ),
        );
      }),
      if (tags.isEmpty) ...[
        const ImportTagButton(),
      ],
    ];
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
                  child: Icon(
                    Symbols.settings,
                    size: 16,
                    color: Kurumi.themeOf(context).colorScheme.onSurfaceVariant,
                    fill: 1,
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
