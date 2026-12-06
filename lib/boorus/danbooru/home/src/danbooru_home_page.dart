// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../core/configs/config/providers.dart';
import '../../../../core/home/widgets.dart';
import '../../../../core/posts/favorites/routes.dart';
import '../../artists/search/routes.dart';
import '../../artists/search/widgets.dart';
import '../../blacklist/routes.dart';
import '../../blacklist/widgets.dart';
import '../../favgroups/listing/routes.dart';
import '../../favgroups/listing/widgets.dart';
import '../../forums/topics/routes.dart';
import '../../forums/topics/widgets.dart';
import '../../pools/listing/routes.dart';
import '../../pools/listing/widgets.dart';
import '../../posts/explores/routes.dart';
import '../../posts/explores/widgets.dart';
import '../../posts/favorites/widgets.dart';
import '../../posts/uploads/widgets.dart';
import '../../saved_searches/feed/routes.dart';
import '../../saved_searches/feed/widgets.dart';
import '../../users/details/routes.dart';
import '../../users/details/widgets.dart';
import '../../users/user/providers.dart';

class DanbooruHomePage extends ConsumerWidget {
  const DanbooruHomePage({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const UploadToDanbooru(
      child: _DanbooruHomePageContent(),
    );
  }
}

class _DanbooruHomePageContent extends ConsumerWidget {
  const _DanbooruHomePageContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configFilter = ref.watchConfigFilter;
    final config = configFilter.auth;
    final loginDetails = ref.watch(booruLoginDetailsProvider(config));

    final userId = ref
        .watch(danbooruCurrentUserProvider(config))
        .maybeWhen(
          data: (user) => user?.id,
          orElse: () => null,
        );

    return HomePageScaffold(
      mobileMenu: [
        if (loginDetails.hasLogin() && userId != null)
          SideMenuTile(
            icon: _Icon(
              KurumiIcons.profile.data,
            ),
            title: Text(context.t.profile.profile),
            onTap: () {
              goToProfilePage(ref);
            },
          ),
        SideMenuTile(
          icon: _Icon(
            KurumiIcons.explore.data,
          ),
          title: Text(context.t.explore.explore),
          onTap: () => goToExplorePage(ref),
        ),
        SideMenuTile(
          icon: _Icon(
            KurumiIcons.album.data,
          ),
          title: Text(context.t.pool.pools),
          onTap: () {
            goToPoolPage(ref);
          },
        ),
        SideMenuTile(
          icon: _Icon(
            KurumiIcons.forum.data,
          ),
          title: Text(context.t.forum.forum),
          onTap: () {
            goToForumPage(ref);
          },
        ),
        SideMenuTile(
          icon: _Icon(
            KurumiIcons.search.data,
          ),
          title: Text(context.t.artists.title),
          onTap: () {
            goToArtistSearchPage(ref);
          },
        ),
        if (loginDetails.hasLogin()) ...[
          SideMenuTile(
            icon: _Icon(
              KurumiIcons.favorite.data,
            ),
            title: Text(context.t.profile.favorites),
            onTap: () {
              goToFavoritesPage(ref);
            },
          ),
          SideMenuTile(
            icon: _Icon(
              KurumiIcons.favoriteGroups.data,
            ),
            title: Text(context.t.favorite_groups.favorite_groups),
            onTap: () {
              goToFavoriteGroupPage(ref);
            },
          ),
          SideMenuTile(
            icon: _Icon(
              KurumiIcons.search.data,
            ),
            title: Text(context.t.saved_search.saved_search),
            onTap: () {
              goToSavedSearchPage(ref);
            },
          ),
          SideMenuTile(
            icon: _Icon(
              KurumiIcons.tag.data,
            ),
            title: Text(
              context.t.blacklisted_tags.blacklisted_tags,
            ),
            onTap: () {
              goToBlacklistedTagPage(ref);
            },
          ),
        ],
      ],
      desktopMenuBuilder: (context, constraints) => [
        HomeNavigationTile(
          value: 1,
          constraints: constraints,
          selectedIcon: KurumiIcons.explore.data,
          icon: KurumiIcons.explore.data,
          title: context.t.explore.explore,
        ),
        HomeNavigationTile(
          value: 2,
          constraints: constraints,
          selectedIcon: KurumiIcons.album.data,
          icon: KurumiIcons.album.data,
          title: context.t.pool.pools,
        ),
        HomeNavigationTile(
          value: 3,
          constraints: constraints,
          selectedIcon: KurumiIcons.forum.data,
          icon: KurumiIcons.forum.data,
          title: context.t.forum.forum,
        ),
        HomeNavigationTile(
          value: 4,
          constraints: constraints,
          selectedIcon: KurumiIcons.search.data,
          icon: KurumiIcons.search.data,
          title: context.t.artists.title,
        ),
        if (loginDetails.hasLogin()) ...[
          if (userId != null)
            HomeNavigationTile(
              value: 5,
              constraints: constraints,
              selectedIcon: KurumiIcons.profile.data,
              icon: KurumiIcons.profile.data,
              title: context.t.profile.profile,
            ),
          HomeNavigationTile(
            value: 6,
            constraints: constraints,
            selectedIcon: KurumiIcons.favorite.data,
            icon: KurumiIcons.favorite.data,
            title: context.t.profile.favorites,
          ),
          HomeNavigationTile(
            value: 7,
            constraints: constraints,
            selectedIcon: KurumiIcons.favoriteGroups.data,
            icon: KurumiIcons.favoriteGroups.data,
            title: context.t.favorite_groups.favorite_groups,
          ),
          HomeNavigationTile(
            value: 8,
            constraints: constraints,
            selectedIcon: KurumiIcons.savedSearch.data,
            icon: KurumiIcons.savedSearch.data,
            title: context.t.saved_search.saved_search,
          ),
          HomeNavigationTile(
            value: 9,
            constraints: constraints,
            selectedIcon: KurumiIcons.tag.data,
            icon: KurumiIcons.tag.data,
            title: context.t.blacklisted_tags.blacklisted_tags,
          ),
        ],
      ],
      desktopViews: [
        // 1
        const DanbooruExplorePageDesktop(),
        // 2
        const DanbooruPoolPage(),
        // 3
        const DanbooruForumPage(),
        // 4
        const DanbooruArtistSearchPage(),
        if (loginDetails.hasLogin()) ...[
          if (userId != null)
            // 5
            const DanbooruProfilePage(
              hasAppBar: false,
            ),
          // 6
          const DanbooruFavoritesPage(),
          // 7
          const FavoriteGroupsPage(),
          // 8
          const SavedSearchFeedPage(),
          // 9
          const DanbooruBlacklistedTagsPage(),
        ],
      ],
    );
  }
}

class _Icon extends StatelessWidget {
  const _Icon(
    this.icon,
  );

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Icon(
      icon,
      fill: Kurumi.themeOf(context).brightness.isLight ? 0 : 1,
    );
  }
}
