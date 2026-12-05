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

class PhilomenaSearchPage extends ConsumerWidget {
  const PhilomenaSearchPage({
    required this.params,
    super.key,
  });

  final SearchParams params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postRepo = ref.watch(
      philomenaPostRepoProvider(ref.watchConfigSearch),
    );

    return SearchPageScaffold(
      params: params,
      fetcher: (page, controller) =>
          postRepo.getPostsFromController(controller.tagSet, page),
      landingViewBuilder: (controller) => SearchLandingView(
        child: DefaultSearchLandingChildren(
          children: [
            DefaultMobileQueryActionSection(controller: controller),
            PhilomenaMetatagsSection(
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
      textMatchers: [?ref.watch(queryMatcherProvider(ref.watchConfigAuth))],
    );
  }
}

const _philomenaUserMetatagStore = UserMetatagStore(
  boxName: 'philomena_user_metatags',
  defaults: philomenaDefaultMetatags,
);

class PhilomenaMetatagsSection extends ConsumerWidget {
  const PhilomenaMetatagsSection({
    super.key,
    this.onOptionTap,
  });

  final ValueChanged<String>? onOptionTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userMetatagsProvider(_philomenaUserMetatagStore);
    final notifier = ref.watch(provider.notifier);
    final helpUrl = Uri.parse(
      ref.watchConfigAuth.url,
    ).resolve('/pages/search_syntax');
    void onHelp() => launchExternalUrl(
      helpUrl,
      mode: ExternalLaunchMode.platformDefault,
      launcher: ref.read(externalUrlLauncherProvider),
    );

    return MetatagsSection(
      onOptionTap: onOptionTap,
      pageBuilder: (context, selected, onSelected) => PhilomenaMetatagPage(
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
