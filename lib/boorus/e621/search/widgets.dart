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
import '../../../foundation/url_launcher.dart';
import '../../../foundation/utils/flutter_utils.dart';
import '../posts/providers.dart';
import '../tags/metatags.dart';
import '../tags/widgets.dart';

class E621SearchPage extends ConsumerWidget {
  const E621SearchPage({
    required this.params,
    super.key,
  });

  final SearchParams params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigSearch;
    final postRepo = ref.watch(e621PostRepoProvider(config));

    return SearchPageScaffold(
      params: params,
      textMatchers: [?ref.watch(queryMatcherProvider(config.auth))],
      fetcher: (page, controller) =>
          postRepo.getPostsFromController(controller.tagSet, page),
      landingViewBuilder: (controller) => SearchLandingView(
        child: DefaultSearchLandingChildren(
          children: [
            DefaultMobileQueryActionSection(controller: controller),
            E621MetatagsSection(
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

const _e621UserMetatagStore = UserMetatagStore(
  boxName: 'e621_user_metatags',
  defaults: e621DefaultMetatags,
);

class E621MetatagsSection extends ConsumerWidget {
  const E621MetatagsSection({
    super.key,
    this.onOptionTap,
  });

  final ValueChanged<String>? onOptionTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userMetatagsProvider(_e621UserMetatagStore);
    final notifier = ref.watch(provider.notifier);
    void onHelp() => launchExternalUrl(
      Uri.parse(ref.watchConfigAuth.url).resolve('help/cheatsheet'),
      mode: ExternalLaunchMode.platformDefault,
      launcher: ref.read(externalUrlLauncherProvider),
    );

    return MetatagsSection(
      onOptionTap: onOptionTap,
      pageBuilder: (context, selected, onSelected) => E621MetatagPage(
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
