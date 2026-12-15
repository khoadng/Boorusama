// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../configs/config/providers.dart';
import '../../../search/histories/providers.dart';
import '../../../search/histories/types.dart';
import '../../../search/histories/widgets.dart';
import '../../../search/queries/providers.dart';
import '../../../search/queries/types.dart';
import '../../../search/search/routes.dart';
import '../../../search/selected_tags/types.dart';
import '../../../widgets/widgets.dart';
import 'confirm_tags_only.dart';

class BulkDownloadTagList extends ConsumerWidget {
  const BulkDownloadTagList({
    required this.tags,
    required this.onSubmit,
    required this.onRemove,
    required this.onHistoryTap,
    super.key,
  });

  final void Function(List<String> tags) onSubmit;
  final void Function(String tag) onRemove;
  final void Function(SearchHistory history) onHistoryTap;
  final SearchTagSet tags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TagChipInput(
      values: tags.list,
      onRemove: onRemove,
      onAdd: () {
        goToQuickSearchPage(
          context,
          ref: ref,
          emptyBuilder: (controller) => ValueListenableBuilder(
            valueListenable: controller,
            builder: (context, value, _) => value.text.isEmpty
                ? ref
                      .watch(searchHistoryProvider)
                      .maybeWhen(
                        data: (data) => SearchHistorySection(
                          maxHistory: 20,
                          showTime: true,
                          histories: data.histories,
                          onHistoryTap: (history) async {
                            final config = ref.readConfigAuth;
                            final localOptions = history.optionsOn(
                              config.booruType.name,
                              searchSiteOf(config.url),
                            );
                            final confirmed = await confirmTagsOnly(
                              context,
                              history.options,
                              showSummary: !localOptions.isEmpty,
                            );
                            if (!confirmed || !context.mounted) return;
                            Navigator.of(context).pop();
                            onHistoryTap(history);
                          },
                        ),
                        error: (_, _) => const SearchHistoryError(),
                        orElse: () => const SizedBox.shrink(),
                      )
                : const SizedBox.shrink(),
          ),
          onSubmitted: (context, text, isRaw) {
            final language = ref.read(
              queryLanguageProvider(ref.readConfigAuth),
            );
            Navigator.of(context).pop();
            onSubmit(isRaw ? [text] : language.parseInput(text));
          },
          onSelected: (tag, _) => onSubmit([tag]),
        );
      },
    );
  }
}
