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

class GelbooruSearchPage extends ConsumerWidget {
  const GelbooruSearchPage({
    required this.params,
    super.key,
  });

  final SearchParams params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigSearch;
    final postRepo = ref.watch(gelbooruPostRepoProvider(config));

    return SearchPageScaffold(
      params: params,
      fetcher: (page, controller) =>
          postRepo.getPostsFromController(controller.tagSet, page),
      landingViewBuilder: (controller) => SearchLandingView(
        child: DefaultSearchLandingChildren(
          children: [
            DefaultMobileQueryActionSection(controller: controller),
            GelbooruMetatagsSection(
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
      textMatchers: [?ref.watch(queryMatcherProvider(config.auth))],
    );
  }
}

final _gelbooruUserMetatagStore = UserMetatagStore(
  boxName: 'gelbooru_user_metatags',
  defaults: gelbooruDefaultMetatags,
);

class GelbooruMetatagsSection extends ConsumerWidget {
  const GelbooruMetatagsSection({
    super.key,
    this.onOptionTap,
  });

  final ValueChanged<String>? onOptionTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userMetatagsProvider(_gelbooruUserMetatagStore);
    final notifier = ref.watch(provider.notifier);
    final onHelp = ref.metatagCheatsheetLauncher(gelbooruMetatagCatalog);

    return MetatagsSection(
      onOptionTap: onOptionTap,
      pageBuilder: (context, selected, onSelected) => GelbooruMetatagPage(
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
