// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../../core/cache/providers.dart';
import '../../../../../../core/configs/config/providers.dart';
import '../../../../../../core/search/queries/providers.dart';
import '../../../../../../core/search/queries/types.dart';
import '../../../../../../core/search/saved/providers.dart';
import '../../../../../../core/search/saved/types.dart';
import '../../../../../../core/tags/favorites/types.dart';
import '../../../../../../core/tags/favorites/widgets.dart';
import '../../../../../../foundation/platform.dart';

const kTagEditFavoriteViewSelectedLabelKey =
    'tag_edit_favorite_view_selected_label';

/// Only positive tag literals can be inserted into an edit. A search chip
/// may contain a whole expression, including removal instructions.
String? editableFavoriteTag(SavedSearch search, QueryLanguage language) {
  if (search.name != null || !search.options.isEmpty) return null;
  final input = search.tags.singleOrNull;
  if (input == null || input.contains(RegExp(r'(^|\s)[~-]'))) return null;
  final tag = search.typed ? language.parseInput(input).singleOrNull : input;
  if (tag == null || tag.isEmpty || tag.contains(RegExp(r'[\s:*]'))) {
    return null;
  }
  final parsed = language.parseTag(tag);
  if (parsed.isExpression ||
      parsed.operator != FilterOperator.none ||
      parsed.metatag != null) {
    return null;
  }
  return tag;
}

class TagEditFavoriteView extends ConsumerStatefulWidget {
  const TagEditFavoriteView({
    required this.onRemoved,
    required this.onAdded,
    required this.isSelected,
    super.key,
  });

  final void Function(String tag) onRemoved;
  final void Function(String tag) onAdded;
  final bool Function(String tag) isSelected;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _TagEditFavoriteViewState();
}

class _TagEditFavoriteViewState extends ConsumerState<TagEditFavoriteView> {
  @override
  Widget build(BuildContext context) {
    final language = ref.watch(queryLanguageProvider(ref.watchConfigAuth));
    final selectedLabel = ref.watch(
      miscDataProvider(kTagEditFavoriteViewSelectedLabelKey),
    );

    return SingleChildScrollView(
      child: FavoriteTagsFilterScope(
        searches: [
          for (final search in ref.watch(savedSearchesOnSiteProvider))
            if (editableFavoriteTag(search, language) case final tag?)
              search.copyWith(tags: [tag]),
        ],
        initialValue: selectedLabel,
        sortType: FavoriteTagsSortType.nameAZ,
        builder: (_, tags, labels, selected) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 8,
              ),
              child: FavoriteTagLabelSelectorField(
                selected: selected,
                labels: labels,
                onSelect: (value) {
                  ref
                      .read(
                        miscDataProvider(
                          kTagEditFavoriteViewSelectedLabelKey,
                        ).notifier,
                      )
                      .put(value);
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: tags.isNotEmpty
                  ? Wrap(
                      spacing: 4,
                      runSpacing: isDesktopPlatform() ? 4 : 0,
                      children: tags.map((search) {
                        final tag = search.tags.single;
                        final selected = widget.isSelected(tag);

                        return KurumiMaterialFilterChip(
                          selected: selected,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          selectedColor: Kurumi.themeOf(
                            context,
                          ).colorScheme.primary,
                          backgroundColor: Kurumi.themeOf(
                            context,
                          ).colorScheme.surface,
                          onSelected: (value) => value
                              ? widget.onAdded(tag)
                              : widget.onRemoved(tag),
                          label: Text(
                            tag,
                            style: TextStyle(
                              color: selected
                                  ? Kurumi.themeOf(
                                      context,
                                    ).colorScheme.onPrimary
                                  : Kurumi.themeOf(
                                      context,
                                    ).colorScheme.onSurface,
                            ),
                          ),
                        );
                      }).toList(),
                    )
                  : const Center(
                      child: Text(
                        'No favorites',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 16,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
