// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../foundation/url_launcher.dart';
import '../../../configs/config/providers.dart';
import '../../../configs/config/types.dart';
import '../../../premiums/providers.dart';
import '../../../search/search/routes.dart';
import '../../../search/selected_tags/query.dart';
import '../../../settings/routes.dart';
import '../../../tags/show/routes.dart';
import '../../../widgets/adaptive_button_row.dart';
import '../../details_manager/routes.dart';
import '../../post/providers.dart';
import '../../post/routes.dart';
import '../../post/types.dart';
import 'toolbars/copy_post_button.dart';

class CommonPostButtonsBuilder extends ConsumerWidget {
  const CommonPostButtonsBuilder({
    required this.builder,
    required this.post,
    required this.onStartSlideshow,
    required this.config,
    required this.configViewer,
    super.key,
    this.copy = true,
  });

  final BooruConfigAuth? config;
  final BooruConfigViewer? configViewer;
  final Widget Function(BuildContext context, List<ButtonData> commonButtons)
  builder;
  final Post post;
  final VoidCallback onStartSlideshow;
  final bool copy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = this.config;
    final configViewer = this.configViewer;

    final postLinkGenerator = config != null
        ? ref.watch(postLinkGeneratorProvider(config))
        : null;

    final loginDetails = config != null
        ? ref.watch(booruLoginDetailsProvider(config))
        : null;
    final hasStrictSFW = loginDetails?.hasStrictSFW ?? true;

    final newerPostsQueryBuilder =
        config != null && config == ref.watchConfigAuth
        ? ref.watch(newerPostsQueryBuilderProvider(config))
        : null;

    final commonButtons = [
      if (copy)
        if (config != null && configViewer != null)
          ButtonData(
            widget: CopyPostButton(
              post: post,
              config: config,
              configViewer: configViewer,
            ),
            title: 'Copy'.hc,
            onTap: () => showPostCopySheet(
              context,
              post: post,
              config: config,
              configViewer: configViewer,
            ),
          ),
      if (postLinkGenerator != null && config != null)
        if (!hasStrictSFW)
          SimpleButtonData(
            icon: KurumiIcons.openInBrowserLegacy.data,
            title: context.t.post.action.view_in_browser,
            onPressed: () => launchExternalUrlString(
              postLinkGenerator.getLink(post),
              launcher: ref.read(externalUrlLauncherProvider),
            ),
          ),
      if (config != null)
        if (post.tags.isNotEmpty)
          SimpleButtonData(
            icon: KurumiIcons.labelLegacy.data,
            title: context.t.post.action.view_tags,
            onPressed: () => goToShowTaglistPage(
              ref,
              post,
              auth: config,
            ),
          ),
      if (post.hasFullView)
        SimpleButtonData(
          icon: KurumiIcons.fullscreenLegacy.data,
          title: context.t.post.action.view_original,
          onPressed: () => goToOriginalImagePage(ref, post),
        ),
      if ((newerPostsQueryBuilder, post.sitePostId) case (
        final buildQuery?,
        final sitePostId?,
      ))
        SimpleButtonData(
          icon: KurumiIcons.sortLegacy.data,
          title: context.t.post.action.view_newer_posts,
          placement: ButtonPlacement.menuOnly,
          onPressed: () => goToSearchPage(
            ref,
            tag: buildQuery(sitePostId),
            queryType: QueryType.simple,
          ),
        ),
      SimpleButtonData(
        icon: KurumiIcons.slideshowLegacy.data,
        title: context.t.post.action.slideshow,
        onPressed: onStartSlideshow,
      ),
      if (ref.watch(showPremiumFeatsProvider))
        SimpleButtonData(
          icon: KurumiIcons.customizeLegacy.data,
          title: context.t.settings.appearance.customize,
          placement: ButtonPlacement.menuOnly,
          onPressed: () {
            goToDetailsLayoutManagerForPreviewWidgets(ref);
          },
        ),
      SimpleButtonData(
        icon: KurumiIcons.settingsLegacy.data,
        title: context.t.settings.settings,
        placement: ButtonPlacement.menuOnly,
        onPressed: () => openImageViewerSettingsPage(ref),
      ),
    ];

    return builder(context, commonButtons);
  }
}
