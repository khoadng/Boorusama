// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../tags/favorites/providers.dart';
import '../../../../tags/favorites/types.dart';
import '../../../../tags/favorites/widgets.dart';
import '../../../../tags/tag/widgets.dart';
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
  });

  final List<TagSearchItem> tags;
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
      firstChild: Row(
        children: [
          _QueryActionsMenu(
            tags: tags,
            onClear: onClear,
            onBulkDownload: onBulkDownload,
          ),
          Expanded(
            child: SizedBox(
              height: 35,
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
                          child: item.isFreeText
                              ? SelectedTagContextMenu(
                                  tag: item.toString(),
                                  child: chip,
                                )
                              : GeneralTagContextMenu(
                                  tag: item.bareTag,
                                  favoriteItemBuilder: (context, ref) =>
                                      KurumiContextMenuTile(
                                        title: favoriteMenuTitle(
                                          context,
                                          ref,
                                          item.toString(),
                                        ),
                                        onTap: () => addOrRemoveFavorite(
                                          context,
                                          ref,
                                          FavoriteDraft(item.toString()),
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
                                  style: Kurumi.themeOf(context)
                                      .textTheme
                                      .bodySmall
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
        ],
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

class _QueryActionsMenu extends ConsumerWidget {
  const _QueryActionsMenu({
    required this.tags,
    required this.onClear,
    required this.onBulkDownload,
  });

  final List<TagSearchItem> tags;
  final VoidCallback onClear;
  final void Function(List<TagSearchItem> tags) onBulkDownload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = tags.toFavoriteDraft();
    final isSaved = ref.watch(
      favoriteTagsProvider.select(
        (favorites) => favorites.any((e) => e.name == draft.name),
      ),
    );

    return KurumiPopupMenuButton(
      maxWidth: 250,
      items: [
        KurumiPopupMenuItem(
          title: Text(context.t.search.remove_all_selected),
          icon: const KurumiIcon(KurumiIcons.clearAll),
          onTap: onClear,
        ),
        KurumiPopupMenuItem(
          title: Text(
            isSaved
                ? context.t.favorite_tags.picker.remove
                : context.t.post.detail.add_to_favorites,
          ),
          icon: Icon(KurumiIcons.star.data, fill: isSaved ? 1 : 0),
          onTap: () => addOrRemoveFavorite(context, ref, draft),
        ),
        KurumiPopupMenuItem(
          title: Text(context.t.sideMenu.bulk_download),
          icon: const KurumiIcon(KurumiIcons.download),
          onTap: () => onBulkDownload(tags),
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
  });

  final String tag;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return KurumiContextMenu(
      menuItemsBuilder: (_) => [
        copyButton(context, tag),
        KurumiContextMenuTile(
          title: favoriteMenuTitle(context, ref, tag),
          onTap: () => addOrRemoveFavorite(
            context,
            ref,
            FavoriteDraft(tag, isRaw: true),
          ),
        ),
      ],
      child: child,
    );
  }
}
