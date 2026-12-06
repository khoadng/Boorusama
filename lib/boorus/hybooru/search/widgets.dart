// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/configs/config/providers.dart';
import '../../../core/search/search/routes.dart';
import '../../../core/search/search/widgets.dart';
import '../../../core/search/syntax/providers.dart';
import '../../../core/tags/metatag/providers.dart';
import '../../../core/tags/metatag/types.dart';
import '../../../foundation/utils/flutter_utils.dart';
import '../posts/providers.dart';
import '../tags/metatags.dart';
import '../tags/widgets.dart';

class HybooruSearchPage extends ConsumerWidget {
  const HybooruSearchPage({
    required this.params,
    super.key,
  });

  final SearchParams params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigSearch;
    final postRepo = ref.watch(hybooruPostRepoProvider(config));

    return SearchPageScaffold(
      params: params,
      textMatchers: [?ref.watch(queryMatcherProvider(config.auth))],
      fetcher: (page, controller) =>
          postRepo.getPostsFromController(controller.tagSet, page),
      landingViewBuilder: (controller) => SearchLandingView(
        child: DefaultSearchLandingChildren(
          children: [
            DefaultMobileQueryActionSection(controller: controller),
            HybooruMetatagsSection(
              onOptionTap: (value) {
                controller.tapRawMetaTag(value);
                controller.focus.requestFocus();
                controller.textController.setTextAndCollapseSelection(
                  '$value:',
                );
              },
            ),
            DefaultMobileFavoriteTagsSection(controller: controller),
            DefaultMobileSearchHistorySection(controller: controller),
          ],
        ),
      ),
    );
  }
}

final _hybooruUserMetatagStore = UserMetatagStore(
  boxName: 'hybooru_user_metatags',
  defaults: hybooruDefaultMetatags,
);

class HybooruMetatagsSection extends ConsumerWidget {
  const HybooruMetatagsSection({
    super.key,
    this.onOptionTap,
  });

  final ValueChanged<String>? onOptionTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userMetatagsProvider(_hybooruUserMetatagStore);
    final notifier = ref.watch(provider.notifier);
    final onHelp = ref.metatagCheatsheetLauncher(hybooruMetatagCatalog);

    return MetatagsSection(
      onOptionTap: onOptionTap,
      pageBuilder: (context, selected, onSelected) => HybooruMetatagPage(
        selected: selected,
        onSelected: onSelected,
        onHelp: onHelp,
      ),
      userMetatags: ref.watch(provider).valueOrNull,
      onHelpRequest: onHelp,
      onUserMetatagDeleted: notifier.delete,
      onUserMetatagAdded: (tag) => notifier.add(tag.name),
    );
  }
}
