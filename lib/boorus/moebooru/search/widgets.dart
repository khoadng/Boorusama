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

class MoebooruSearchPage extends ConsumerWidget {
  const MoebooruSearchPage({
    required this.params,
    super.key,
  });

  final SearchParams params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postRepo = ref.watch(moebooruPostRepoProvider(ref.watchConfigSearch));

    return SearchPageScaffold(
      params: params,
      textMatchers: [?ref.watch(queryMatcherProvider(ref.watchConfigAuth))],
      fetcher: (page, controller) =>
          postRepo.getPostsFromController(controller.tagSet, page),
      landingViewBuilder: (controller) => SearchLandingView(
        child: DefaultSearchLandingChildren(
          children: [
            DefaultMobileQueryActionSection(controller: controller),
            MoebooruMetatagsSection(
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

const _moebooruUserMetatagStore = UserMetatagStore(
  boxName: 'moebooru_user_metatags',
  defaults: moebooruDefaultMetatags,
);

class MoebooruMetatagsSection extends ConsumerWidget {
  const MoebooruMetatagsSection({
    super.key,
    this.onOptionTap,
  });

  final ValueChanged<String>? onOptionTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userMetatagsProvider(_moebooruUserMetatagStore);
    final notifier = ref.watch(provider.notifier);
    final cheatsheetUrl = Uri.parse(
      ref.watchConfigAuth.url,
    ).resolve('help/cheatsheet');
    void onHelp() => launchExternalUrl(
      cheatsheetUrl,
      mode: ExternalLaunchMode.platformDefault,
      launcher: ref.read(externalUrlLauncherProvider),
    );

    return MetatagsSection(
      onOptionTap: onOptionTap,
      pageBuilder: (context, selected, onSelected) => MoebooruMetatagPage(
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
