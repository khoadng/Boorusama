// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/configs/config/providers.dart';
import '../../../core/search/search/routes.dart';
import '../../../core/search/search/widgets.dart';
import '../../../core/search/syntax/providers.dart';
import '../../../core/tags/metatag/providers.dart';
import '../../../core/tags/metatag/types.dart';
import '../../../foundation/html.dart';
import '../../../foundation/utils/flutter_utils.dart';
import '../configs/providers.dart';
import '../posts/providers.dart';
import '../tags/metatags.dart';
import '../tags/widgets.dart';

class SzurubooruSearchPage extends ConsumerWidget {
  const SzurubooruSearchPage({
    required this.params,
    super.key,
  });

  final SearchParams params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigSearch;
    final loginDetails = ref.watch(szurubooruLoginDetailsProvider(config.auth));
    final postRepo = ref.watch(szurubooruPostRepoProvider(config));

    return SearchPageScaffold(
      landingViewBuilder: (controller) => SearchLandingView(
        child: DefaultSearchLandingChildren(
          notice: switch (loginDetails.hasLogin()) {
            true => null,
            false => KurumiInfoContainer(
              contentBuilder: (context) => const AppHtml(
                data: 'You need to log in to use <b>Szurubooru</b> tag completion.',
              ),
            ),
          },
          children: [
            DefaultMobileQueryActionSection(controller: controller),
            SzurubooruMetatagsSection(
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
      params: params,
      textMatchers: [?ref.watch(queryMatcherProvider(config.auth))],
      fetcher: (page, controller) =>
          postRepo.getPostsFromController(controller.tagSet, page),
    );
  }
}

final _szurubooruUserMetatagStore = UserMetatagStore(
  boxName: 'szurubooru_user_metatags',
  defaults: szurubooruDefaultMetatags,
);

class SzurubooruMetatagsSection extends ConsumerWidget {
  const SzurubooruMetatagsSection({
    super.key,
    this.onOptionTap,
  });

  final ValueChanged<String>? onOptionTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userMetatagsProvider(_szurubooruUserMetatagStore);
    final notifier = ref.watch(provider.notifier);
    final onHelp = ref.metatagCheatsheetLauncher(szurubooruMetatagCatalog);

    return MetatagsSection(
      onOptionTap: onOptionTap,
      pageBuilder: (context, selected, onSelected) => SzurubooruMetatagPage(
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
