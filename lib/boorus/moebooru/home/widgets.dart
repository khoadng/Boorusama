// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/cupertino.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/boorus/engine/providers.dart';
import '../../../core/configs/config/providers.dart';
import '../../../core/home/widgets.dart';
import '../../../core/posts/favorites/routes.dart';
import '../configs/providers.dart';
import '../popular/widgets.dart';

class MoebooruHomePage extends ConsumerStatefulWidget {
  const MoebooruHomePage({
    super.key,
  });

  @override
  ConsumerState<MoebooruHomePage> createState() => _MoebooruHomePageState();
}

class _MoebooruHomePageState extends ConsumerState<MoebooruHomePage> {
  @override
  Widget build(BuildContext context) {
    final config = ref.watchConfigAuth;
    final loginDetails = ref.watch(moebooruLoginDetailsProvider(config));
    final favoritesPageBuilder = ref
        .watch(booruBuilderProvider(config))
        ?.favoritesPageBuilder;

    return HomePageScaffold(
      mobileMenu: [
        SideMenuTile(
          icon: const KurumiIcon(
            KurumiIcons.explore,
            filled: true,
          ),
          title: Text(context.t.explore.popular),
          onTap: () => Navigator.of(context).push(
            CupertinoPageRoute(
              settings: const RouteSettings(name: 'popular'),
              builder: (_) => Scaffold(
                appBar: AppBar(
                  title: Text(context.t.explore.popular),
                ),
                body: const MoebooruPopularPage(),
              ),
            ),
          ),
        ),
        SideMenuTile(
          icon: const KurumiIcon(
            KurumiIcons.popular,
            filled: true,
          ),
          title: Text(context.t.explore.hot),
          onTap: () => Navigator.of(context).push(
            CupertinoPageRoute(
              settings: const RouteSettings(name: 'hot'),
              builder: (_) => Scaffold(
                appBar: AppBar(
                  title: Text(context.t.explore.hot),
                ),
                body: const MoebooruPopularRecentPage(),
              ),
            ),
          ),
        ),
        if (loginDetails.hasLogin()) ...[
          SideMenuTile(
            icon: const KurumiIcon(
              KurumiIcons.favorite,
              filled: true,
            ),
            title: Text(context.t.profile.favorites),
            onTap: () {
              goToFavoritesPage(ref);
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
          title: 'Popular',
        ),
        HomeNavigationTile(
          value: 2,
          constraints: constraints,
          selectedIcon: KurumiIcons.popular.data,
          icon: KurumiIcons.popular.data,
          title: 'Hot',
        ),
        if (favoritesPageBuilder != null && loginDetails.hasLogin())
          HomeNavigationTile(
            value: 3,
            constraints: constraints,
            selectedIcon: KurumiIcons.favorite.data,
            icon: KurumiIcons.favorite.data,
            title: 'Favorites',
          ),
      ],
      desktopViews: [
        const MoebooruPopularPage(),
        const MoebooruPopularRecentPage(),
        if (favoritesPageBuilder != null && loginDetails.hasLogin())
          favoritesPageBuilder(context),
      ],
    );
  }
}
