// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../foundation/boot/providers.dart';
import '../../../blacklists/routes.dart';
import '../../../blacklists/widgets.dart';
import '../../../bookmarks/routes.dart';
import '../../../bookmarks/widgets.dart';
import '../../../bulk_downloads/routes.dart';
import '../../../bulk_downloads/widgets.dart';
import '../../../donate/routes.dart';
import '../../../download_manager/routes.dart';
import '../../../download_manager/widgets.dart';
import '../../../premiums/providers.dart';
import '../../../premiums/routes.dart';
import '../../../premiums/types.dart';
import '../../../search/search/routes.dart';
import '../../../search/search/widgets.dart';
import '../../../settings/routes.dart';
import '../../../tags/favorites/routes.dart';
import '../../../tags/favorites/widgets.dart';
import '../types/custom_home.dart';
import '../types/home_destination.dart';

/// Destinations every booru shares, listed after the booru's own.
final homeLibraryDestinationsProvider = Provider<List<HomeDestination>>((ref) {
  final viewKey = ref.watch(customHomeViewKeyProvider);

  return [
    if (viewKey != null && viewKey.isAlt)
      HomeDestination(
        id: 'search',
        icon: KurumiIcons.search,
        label: (context) => context.t.settings.search.search,
        page: (_) => const SearchPage(),
        open: (_, ref) => goToSearchPage(ref),
      ),
    HomeDestination(
      id: 'bookmarks',
      icon: KurumiIcons.bookmark,
      label: (context) => context.t.sideMenu.your_bookmarks,
      page: (_) => const BookmarkPage(),
      open: (_, ref) => goToBookmarkPage(ref),
    ),
    HomeDestination(
      id: 'blacklist',
      icon: KurumiIcons.blacklist,
      label: (context) => context.t.sideMenu.your_blacklist,
      page: (_) => const BlacklistedTagPage(),
      open: (_, ref) => goToGlobalBlacklistedTagsPage(ref),
    ),
    HomeDestination(
      id: 'favorite_tags',
      icon: KurumiIcons.tag,
      label: (context) => context.t.favorite_tags.title,
      page: (_) => const FavoriteTagsPage(),
      open: (_, ref) => goToFavoriteTagsPage(ref),
    ),
    HomeDestination(
      id: 'bulk_download',
      icon: KurumiIcons.bulkDownload,
      label: (context) => context.t.sideMenu.bulk_download,
      page: (_) => const BulkDownloadPage(),
      open: (context, ref) => goToBulkDownloadPage(context, null, ref: ref),
    ),
    HomeDestination(
      id: 'download_manager',
      icon: KurumiIcons.download,
      label: (context) => context.t.sideMenu.download_manager,
      page: (_) => const DownloadManagerGatewayPage(),
      open: (_, ref) => goToDownloadManagerPage(ref),
    ),
  ];
});

/// App-level actions at the bottom of the menu. None has a page, so they open
/// the same way from the drawer and the sidebar.
final homeFooterDestinationsProvider = Provider<List<HomeDestination>>((ref) {
  final isFossBuild = ref.watch(isFossBuildProvider);
  final offerPremium =
      ref.watch(showPremiumFeatsProvider) &&
      !kForcePremium &&
      !ref.watch(hasPremiumProvider);

  return [
    if (isFossBuild)
      HomeDestination(
        id: 'donate',
        icon: KurumiIcons.favorite,
        filled: true,
        iconColor: Colors.red,
        label: (context) => context.t.donation.donate,
        open: (_, ref) => goToDonationPage(ref),
      )
    else if (offerPremium)
      HomeDestination(
        id: 'premium',
        icon: KurumiIcons.favorite,
        filled: true,
        iconColor: Colors.red,
        label: (context) =>
            context.t.premium.get_premium(brand: kPremiumBrandName),
        open: (_, ref) => goToPremiumPage(ref),
      ),
    HomeDestination(
      id: 'support',
      icon: KurumiIcons.question,
      filled: true,
      label: (context) => context.t.sideMenu.get_support,
      open: (_, ref) => goToSettingsPage(ref, scrollTo: 'support'),
    ),
    HomeDestination(
      id: 'settings',
      icon: KurumiIcons.settings,
      filled: true,
      label: (context) => context.t.sideMenu.settings,
      open: (_, ref) => goToSettingsPage(ref),
    ),
  ];
});
