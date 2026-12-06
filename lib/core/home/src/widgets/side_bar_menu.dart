// Dart imports:
import 'dart:math';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../foundation/boot/providers.dart';
import '../../../blacklists/routes.dart';
import '../../../bookmarks/routes.dart';
import '../../../bulk_downloads/routes.dart';
import '../../../configs/config/providers.dart';
import '../../../configs/manage/widgets.dart';
import '../../../donate/routes.dart';
import '../../../download_manager/routes.dart';
import '../../../premiums/providers.dart';
import '../../../premiums/routes.dart';
import '../../../premiums/types.dart';
import '../../../search/search/routes.dart';
import '../../../settings/providers.dart';
import '../../../settings/routes.dart';
import '../../../tags/favorites/routes.dart';
import '../../constants.dart';
import '../types/custom_home.dart';
import 'side_menu_tile.dart';

class SideBarMenu extends ConsumerWidget {
  const SideBarMenu({
    super.key,
    this.width,
    this.initialContent,
    this.content,
    this.padding,
  });

  final double? width;
  final EdgeInsets? padding;
  final List<Widget>? initialContent;
  final List<Widget>? content;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position = ref.watch(
      settingsProvider.select((value) => value.booruConfigSelectorPosition),
    );
    final viewKey = ref.watch(customHomeViewKeyProvider);
    final hasPremium = ref.watch(hasPremiumProvider);
    final theme = Kurumi.themeOf(context);
    final colorScheme = theme.colorScheme;
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final hasConfigs = ref.watch(hasBooruConfigsProvider);
    final isFossBuild = ref.watch(isFossBuildProvider);

    return Container(
      color: colorScheme.surfaceContainerLow,
      constraints: BoxConstraints.expand(
        width: min(MediaQuery.sizeOf(context).width * 0.85, 400),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (position.isSide)
            ColoredBox(
              color: colorScheme.surface,
              child: const SafeArea(
                bottom: false,
                child: BooruSelector(),
              ),
            ),
          VerticalDivider(
            color: colorScheme.outlineVariant,
            thickness: 0.25,
            width: 1,
          ),
          Expanded(
            child: ColoredBox(
              color: colorScheme.surfaceContainerLow,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (initialContent != null)
                      SizedBox(
                        height: viewPadding.top,
                      )
                    else
                      const SizedBox(height: 28),
                    if (hasConfigs)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: CurrentBooruTile(
                          minWidth: kMinSideBarWidth,
                        ),
                      )
                    else
                      const SizedBox(
                        height: 24,
                      ),
                    if (initialContent != null)
                      ...initialContent!.map(
                        (e) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: e,
                        ),
                      ),
                    if (initialContent != null)
                      const Divider(
                        thickness: 0.75,
                      ),
                    if (content != null) ...[
                      ...content!.map(
                        (e) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: e,
                        ),
                      ),
                    ] else
                      ...[
                        if (viewKey != null && viewKey.isAlt)
                          SideMenuTile(
                            icon: const KurumiIcon(KurumiIcons.search),
                            title: Text(context.t.settings.search.search),
                            onTap: () {
                              goToSearchPage(ref);
                            },
                          ),
                        SideMenuTile(
                          icon: const KurumiIcon(KurumiIcons.favorite),
                          title: Text(context.t.sideMenu.your_bookmarks),
                          onTap: () {
                            goToBookmarkPage(ref);
                          },
                        ),
                        SideMenuTile(
                          icon: const KurumiIcon(KurumiIcons.list),
                          title: Text(context.t.sideMenu.your_blacklist),
                          onTap: () {
                            goToGlobalBlacklistedTagsPage(ref);
                          },
                        ),
                        SideMenuTile(
                          icon: const KurumiIcon(KurumiIcons.tag),
                          title: Text(context.t.favorite_tags.title),
                          onTap: () {
                            goToFavoriteTagsPage(ref);
                          },
                        ),
                        SideMenuTile(
                          icon: const KurumiIcon(KurumiIcons.bulkDownload),
                          title: Text(context.t.sideMenu.bulk_download),
                          onTap: () {
                            goToBulkDownloadPage(
                              context,
                              null,
                              ref: ref,
                            );
                          },
                        ),
                        SideMenuTile(
                          icon: const KurumiIcon(KurumiIcons.download),
                          title: Text(context.t.sideMenu.download_manager),
                          onTap: () {
                            goToDownloadManagerPage(ref);
                          },
                        ),
                        const Divider(
                          key: ValueKey('divider'),
                          thickness: 0.75,
                        ),
                        if (isFossBuild)
                          SideMenuTile(
                            icon: const KurumiIcon(
                              KurumiIcons.favorite,
                              filled: true,
                              color: Colors.red,
                            ),
                            title: Text(context.t.donation.donate),
                            onTap: () {
                              goToDonationPage(ref);
                            },
                          )
                        else if (ref.watch(showPremiumFeatsProvider) &&
                            !kForcePremium &&
                            !hasPremium)
                          SideMenuTile(
                            icon: const KurumiIcon(
                              KurumiIcons.favorite,
                              filled: true,
                              color: Colors.red,
                            ),
                            title: Text(
                              context.t.premium.get_premium(
                                brand: kPremiumBrandName,
                              ),
                            ),
                            onTap: () {
                              goToPremiumPage(ref);
                            },
                          ),
                        SideMenuTile(
                          icon: const KurumiIcon(
                            KurumiIcons.question,
                            filled: true,
                          ),
                          title: Text(context.t.sideMenu.get_support),
                          onTap: () {
                            goToSettingsPage(ref, scrollTo: 'support');
                          },
                        ),
                        SideMenuTile(
                          icon: const KurumiIcon(
                            KurumiIcons.settings,
                            filled: true,
                          ),
                          title: Text(context.t.sideMenu.settings),
                          onTap: () {
                            goToSettingsPage(ref);
                          },
                        ),
                      ].map(
                        (e) => Padding(
                          padding: e.key != const ValueKey('divider')
                              ? const EdgeInsets.symmetric(horizontal: 8)
                              : EdgeInsets.zero,
                          child: e,
                        ),
                      ),
                    SizedBox(
                      height: viewPadding.bottom + 12,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
