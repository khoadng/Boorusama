// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/configs/config/providers.dart';
import '../../../core/posts/post/providers.dart';
import '../../../core/search/search/routes.dart';
import '../../../core/search/search/widgets.dart';
import '../../../core/search/syntax/providers.dart';
import '../../../core/tags/metatag/providers.dart';
import '../../../core/tags/metatag/types.dart';
import '../../../foundation/url_launcher.dart';
import '../../../foundation/utils/flutter_utils.dart';
import '../tags/metatags.dart';
import '../tags/widgets.dart';

class SankakuSearchPage extends ConsumerWidget {
  const SankakuSearchPage({
    required this.params,
    super.key,
  });

  final SearchParams params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postRepo = ref.watch(postRepoProvider(ref.watchConfigSearch));

    return SearchPageScaffold(
      params: params,
      textMatchers: [?ref.watch(queryMatcherProvider(ref.watchConfigAuth))],
      fetcher: (page, controller) =>
          postRepo.getPostsFromController(controller.tagSet, page),
      landingViewBuilder: (controller) => SearchLandingView(
        child: DefaultSearchLandingChildren(
          children: [
            DefaultMobileQueryActionSection(controller: controller),
            SankakuMetatagsSection(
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

const _sankakuUserMetatagStore = UserMetatagStore(
  boxName: 'sankaku_user_metatags',
  defaults: kSankakuDefaultMetatags,
);

const _cheatsheetUrl = 'https://chan.sankakucomplex.com/en/help/cheatsheet';

class SankakuMetatagsSection extends ConsumerWidget {
  const SankakuMetatagsSection({
    super.key,
    this.onOptionTap,
  });

  final ValueChanged<String>? onOptionTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userMetatagsProvider(_sankakuUserMetatagStore);
    final notifier = ref.watch(provider.notifier);
    final onHelp = switch (Uri.tryParse(ref.watchConfigAuth.url)?.host) {
      final host? when !host.contains('idol') => () => launchExternalUrl(
        Uri.parse(_cheatsheetUrl),
        mode: ExternalLaunchMode.platformDefault,
        launcher: ref.read(externalUrlLauncherProvider),
      ),
      _ => null,
    };

    return MetatagsSection(
      onOptionTap: onOptionTap,
      pageBuilder: (context, selected, onSelected) => SankakuMetatagPage(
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
