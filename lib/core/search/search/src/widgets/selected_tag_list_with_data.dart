// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../bulk_downloads/routes.dart';
import '../../../../configs/config/types.dart';
import '../../../../configs/create/routes.dart';
import '../../../../settings/providers.dart';
import '../../../options/types.dart';
import '../../../queries/providers.dart';
import '../../../selected_tags/providers.dart';
import '../types/search_bar_position.dart';
import 'selected_tag_list.dart';

class SelectedTagListWithData extends ConsumerWidget {
  const SelectedTagListWithData({
    required this.controller,
    required this.config,
    super.key,
    this.flexibleBorderPosition = true,
    this.optionsController,
  });

  final SelectedTagController controller;
  final SearchOptionsController? optionsController;
  final bool flexibleBorderPosition;
  final BooruConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagComposer = ref.watch(tagQueryComposerProvider(config.search));
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final searchBarPosition = ref.watch(searchBarPositionProvider);

    final borderSide = BorderSide(
      color: colorScheme.outlineVariant,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: flexibleBorderPosition
            ? Border(
                bottom: searchBarPosition == SearchBarPosition.top
                    ? borderSide
                    : BorderSide.none,
                top: searchBarPosition == SearchBarPosition.bottom
                    ? borderSide
                    : BorderSide.none,
              )
            : Border(
                bottom: borderSide,
              ),
      ),
      child: ValueListenableBuilder(
        valueListenable: controller,
        builder: (context, tags, child) {
          return tags.isNotEmpty
              ? SelectedTagList(
                  extraTagsCount: tagComposer.compose([]).length,
                  onOtherTagsCountTap: () {
                    goToUpdateBooruConfigPage(
                      ref,
                      config: config,
                      initialTab: 'search',
                    );
                  },
                  tags: tags,
                  optionsController: optionsController,
                  onClear: () {
                    controller.clear();
                  },
                  onDelete: (tag) {
                    controller.removeTag(tag);
                  },
                  onUpdate: (oldTag, newTag) {
                    controller.editTag(oldTag, newTag);
                  },
                  onBulkDownload: (tags) => goToBulkDownloadPage(
                    context,
                    tags.map((e) => e.originalTag).toList(),
                    ref: ref,
                    options:
                        optionsController?.value ?? SearchOptionValues.empty,
                  ),
                )
              : const SizedBox.shrink();
        },
      ),
    );
  }
}
