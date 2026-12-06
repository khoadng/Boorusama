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
      destinations: [
        HomeDestination(
          id: 'explore',
          icon: KurumiIcons.explore,
          label: (context) => context.t.explore.explore,
          page: (_) => const DanbooruExplorePageDesktop(),
          open: (_, ref) => goToExplorePage(ref),
        ),
        HomeDestination(
          id: 'pools',
          icon: KurumiIcons.album,
          label: (context) => context.t.pool.pools,
          page: (_) => const DanbooruPoolPage(),
          open: (_, ref) => goToPoolPage(ref),
        ),
        HomeDestination(
          id: 'forum',
          icon: KurumiIcons.forum,
          label: (context) => context.t.forum.forum,
          page: (_) => const DanbooruForumPage(),
          open: (_, ref) => goToForumPage(ref),
        ),
        HomeDestination(
          id: 'artists',
          icon: KurumiIcons.search,
          label: (context) => context.t.artists.title,
          page: (_) => const DanbooruArtistSearchPage(),
          open: (_, ref) => goToArtistSearchPage(ref),
        ),
        if (loginDetails.hasLogin()) ...[
          if (userId != null)
            HomeDestination(
              id: 'profile',
              icon: KurumiIcons.profile,
              label: (context) => context.t.profile.profile,
              page: (_) => const DanbooruProfilePage(hasAppBar: false),
              open: (_, ref) => goToProfilePage(ref),
            ),

          HomeDestination(
            id: 'favorites',
            icon: KurumiIcons.favorite,
            label: (context) => context.t.profile.favorites,
            page: (_) => const DanbooruFavoritesPage(),
            open: (_, ref) => goToFavoritesPage(ref),
          ),
          HomeDestination(
            id: 'favorite_groups',
            icon: KurumiIcons.favoriteGroups,
            label: (context) => context.t.favorite_groups.favorite_groups,
            page: (_) => const FavoriteGroupsPage(),
            open: (_, ref) => goToFavoriteGroupPage(ref),
          ),
          HomeDestination(
            id: 'saved_search',
            icon: KurumiIcons.savedSearch,
            label: (context) => context.t.saved_search.saved_search,
            page: (_) => const SavedSearchFeedPage(),
            open: (_, ref) => goToSavedSearchPage(ref),
          ),
          HomeDestination(
            id: 'blacklisted_tags',
            icon: KurumiIcons.tag,
            label: (context) => context.t.blacklisted_tags.blacklisted_tags,
            page: (_) => const DanbooruBlacklistedTagsPage(),
            open: (_, ref) => goToBlacklistedTagPage(ref),
          ),
        ],
      ],
    );
  }
}
