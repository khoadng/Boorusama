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
import '../favorites/widgets.dart';
import '../tops/widgets.dart';
import '../users/widgets.dart';

class AnimePicturesHomePage extends ConsumerStatefulWidget {
  const AnimePicturesHomePage({
    super.key,
  });

  @override
  ConsumerState<AnimePicturesHomePage> createState() =>
      _AnimePicturesHomePageState();
}

class _AnimePicturesHomePageState extends ConsumerState<AnimePicturesHomePage> {
  @override
  Widget build(BuildContext context) {
    final config = ref.watchConfigAuth;
    final favoritePageBuilder = ref
        .watch(booruBuilderProvider(config))
        ?.favoritesPageBuilder;

    return HomePageScaffold(
      mobileMenu: [
        SideMenuTile(
          icon: const KurumiIcon(
            KurumiIcons.explore,
            filled: true,
          ),
          title: Text(context.t.explore.top),
          onTap: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => Scaffold(
                appBar: AppBar(
                  title: Text(context.t.explore.top),
                ),
                body: const AnimePicturesTopPage(),
              ),
            ),
          ),
        ),
        if (favoritePageBuilder != null && config.passHash != null)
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
      desktopMenuBuilder: (context, constraints) => [
        HomeNavigationTile(
          value: 1,
          constraints: constraints,
          selectedIcon: KurumiIcons.explore.data,
          icon: KurumiIcons.explore.data,
          title: context.t.explore.top,
        ),
        if (favoritePageBuilder != null && config.passHash != null)
          HomeNavigationTile(
            value: 2,
            constraints: constraints,
            selectedIcon: KurumiIcons.favorite.data,
            icon: KurumiIcons.favorite.data,
            title: context.t.profile.favorites,
          ),
      ],
      desktopViews: [
        const AnimePicturesTopPage(),
        if (favoritePageBuilder != null && config.passHash != null)
          const AnimePicturesCurrentUserIdScope(
            child: AnimePicturesFavoritesPage(),
          ),
      ],
    );
  }
}
