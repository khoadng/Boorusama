// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../tags/favorites/widgets.dart';
import '../../../../tags/tag/widgets.dart';
import '../../../options/types.dart';
import '../../../saved/providers.dart';
import '../../../selected_tags/types.dart';
import 'selected_tag_chip.dart';

class SelectedTagList extends StatelessWidget {
  const SelectedTagList({
    required this.tags,
    required this.onClear,
    required this.onDelete,
    required this.onUpdate,
    required this.onBulkDownload,
    super.key,
    this.extraTagsCount,
    this.onOtherTagsCountTap,
    this.optionsController,
  });

  final List<TagSearchItem> tags;
  final SearchOptionsController? optionsController;
  final VoidCallback onClear;
  final void Function(TagSearchItem tag) onDelete;
  final void Function(TagSearchItem oldTag, String newTag)? onUpdate;
  final void Function(List<TagSearchItem> tags) onBulkDownload;
  final int? extraTagsCount;
  final void Function()? onOtherTagsCountTap;

  @override
  Widget build(BuildContext context) {
    final tagItems = [
      ...tags,
      if (extraTagsCount != null && extraTagsCount! > 0)
        context.t.tags.other_counter(
          n: extraTagsCount!,
        ),
    ];

    return KurumiAnimatedCrossFade(
      firstChild: _QueryRow(
        tags: tags,
        optionsController: optionsController,
        onClear: onClear,
        onBulkDownload: onBulkDownload,
        child: SizedBox(
          height:
              20 +
              MediaQuery.textScalerOf(context)
                  .scale(15)
                  .clamp(15.0, double.infinity),
          child: ListView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            scrollDirection: Axis.horizontal,
            itemCount: tagItems.length,
            itemBuilder: (context, index) {
              final it = tagItems[index];

              return switch (it) {
                final TagSearchItem item => Builder(
                  builder: (context) {
                    final chip = SelectedTagChip(
                      tagSearchItem: item,
                      onDeleted: () => onDelete(item),
                      onUpdated: (tag) => onUpdate?.call(item, tag),
                    );

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: item.isExpression
                          ? SelectedTagContextMenu(
                              tag: item.originalTag,
                              optionsController: optionsController,
                              child: chip,
                            )
                          : GeneralTagContextMenu(
                              tag: item.bareTag,
                              favoriteItemBuilder: (context, ref) =>
                                  favoriteMenuTile(
                                    context,
                                    ref,
                                    favoriteDraftFor(
                                      context,
                                      ref,
                                      [item.originalTag],
                                      options: optionsController,
                                    ),
                                  ),
                              child: chip,
                            ),
                    );
                  },
                ),
                final String otherTagsCount => Center(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      customBorder: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      onTap: onOtherTagsCountTap,
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            KurumiIcon(
                              KurumiIcons.add,
                              size: 14,
                              color: Kurumi.themeOf(
                                context,
                              ).colorScheme.outline.withValues(alpha: 0.75),
                            ),
                            Text(
                              otherTagsCount,
                              style: Kurumi.themeOf(context).textTheme.bodySmall
                                  ?.copyWith(
                                    letterSpacing: 0,
                                    color: Kurumi.themeOf(context)
                                        .colorScheme
                                        .outline
                                        .withValues(alpha: 0.5),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                _ => Text('Unknown type: ${it.runtimeType}'),
              };
            },
          ),
        ),
      ),
      secondChild: const SizedBox.shrink(),
      crossFadeState: tags.isNotEmpty
          ? CrossFadeState.showFirst
          : CrossFadeState.showSecond,
      duration: const Duration(
        milliseconds: 100,
      ),
    );
  }
}

class _QueryRow extends ConsumerWidget {
  const _QueryRow({
    required this.child,
    required this.tags,
    required this.onClear,
    required this.onBulkDownload,
    this.optionsController,
  });

  final Widget child;
  final List<TagSearchItem> tags;
  final VoidCallback onClear;
  final void Function(List<TagSearchItem> tags) onBulkDownload;
  final SearchOptionsController? optionsController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(savedSearchesOnSiteProvider);

    return switch (optionsController) {
      final controller? => ValueListenableBuilder(
        valueListenable: controller,
        builder: (context, _, _) => _buildRow(context, ref),
      ),
      null => _buildRow(context, ref),
    };
  }

  Widget _buildRow(BuildContext context, WidgetRef ref) {
    final draft = favoriteDraftFor(
      context,
      ref,
      [for (final tag in tags) tag.originalTag],
      options: optionsController,
    );
    final isSaved = isFavoriteSaved(ref, draft);
    final colors = Kurumi.themeOf(context).colorScheme;

    void toggleFavorite() => addOrRemoveFavorite(context, ref, draft);

    return Row(
      children: [
        KurumiPopupMenuButton(
          maxWidth: 250,
          items: [
            KurumiPopupMenuItem(
              title: Text(context.t.search.remove_all_selected),
              icon: const KurumiIcon(KurumiIcons.clearAll),
              onTap: onClear,
            ),
            KurumiPopupMenuItem(
              title: Text(favoriteMenuTitle(context, ref, draft)),
              icon: Icon(KurumiIcons.star.data, fill: isSaved ? 1 : 0),
              onTap: toggleFavorite,
            ),
            KurumiPopupMenuItem(
              title: Text(context.t.sideMenu.bulk_download),
              icon: const KurumiIcon(KurumiIcons.download),
              onTap: () => onBulkDownload(tags),
            ),
          ],
        ),
        Expanded(child: child),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: IconButton(
            tooltip: isSaved
                ? context.t.favorite_tags.picker.remove
                : context.t.favorite_tags.save_search,
            onPressed: toggleFavorite,
            icon: KurumiIcon(
              KurumiIcons.star,
              size: 22,
              filled: isSaved,
              color: isSaved ? colors.primary : colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class SelectedTagContextMenu extends ConsumerWidget
    with TagContextMenuItemsMixin {
  const SelectedTagContextMenu({
    required this.tag,
    required this.child,
    super.key,
    this.optionsController,
  });

  final String tag;
  final Widget child;
  final SearchOptionsController? optionsController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return KurumiContextMenu(
      menuItemsBuilder: (_) => [
        copyButton(context, tag),
        favoriteMenuTile(
          context,
          ref,
          favoriteDraftFor(context, ref, [tag], options: optionsController),
        ),
      ],
      child: child,
    );
  }
}
