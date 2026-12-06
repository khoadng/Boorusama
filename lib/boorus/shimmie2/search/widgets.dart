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

class Shimmie2SearchPage extends ConsumerWidget {
  const Shimmie2SearchPage({
    required this.params,
    super.key,
  });

  final SearchParams params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postRepo = ref.watch(
      shimmie2PostRepoProvider(ref.watchConfigSearch),
    );

    return SearchPageScaffold(
      params: params,
      fetcher: (page, controller) =>
          postRepo.getPostsFromController(controller.tagSet, page),
      landingViewBuilder: (controller) => SearchLandingView(
        child: DefaultSearchLandingChildren(
          children: [
            DefaultMobileQueryActionSection(controller: controller),
            Shimmie2MetatagsSection(
              onOptionTap: (value) {
                controller.tapRawMetaTag(value);
                controller.focus.requestFocus();
                controller.textController.setTextAndCollapseSelection(
                  metatagQueryText(value),
                );
              },
            ),
            DefaultMobileFavoriteTagsSection(controller: controller),
            DefaultMobileSearchHistorySection(controller: controller),
          ],
        ),
      ),
      textMatchers: [?ref.watch(queryMatcherProvider(ref.watchConfigAuth))],
    );
  }
}

final _shimmie2UserMetatagStore = UserMetatagStore(
  boxName: 'shimmie2_user_metatags',
  defaults: shimmie2DefaultMetatags,
);

class Shimmie2MetatagsSection extends ConsumerWidget {
  const Shimmie2MetatagsSection({
    super.key,
    this.onOptionTap,
  });

  final ValueChanged<String>? onOptionTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userMetatagsProvider(_shimmie2UserMetatagStore);
    final notifier = ref.watch(provider.notifier);
    final onHelp = ref.metatagCheatsheetLauncher(shimmie2MetatagCatalog);

    return MetatagsSection(
      onOptionTap: onOptionTap,
      pageBuilder: (context, selected, onSelected) => Shimmie2MetatagPage(
        selected: selected,
        onSelected: onSelected,
        onHelp: onHelp,
        onComparisonSelected: notifier.add,
      ),
      userMetatags: ref.watch(provider).valueOrNull,
      onHelpRequest: onHelp,
      onUserMetatagDeleted: notifier.delete,
      onUserMetatagAdded: (tag) => notifier.add(tag.name),
    );
  }
}
