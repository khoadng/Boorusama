// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/boorus/engine/providers.dart';
import '../../../core/configs/config/providers.dart';
import '../../../core/home/widgets.dart';
import '../../../core/posts/favorites/routes.dart';
import '../configs/extra_data.dart';
import '../favorites/widgets.dart';
import '../users/routes.dart';
import '../users/widgets.dart';

class EshuushuuHomePage extends ConsumerWidget {
  const EshuushuuHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigAuth;
    final loginDetails = ref.watch(booruLoginDetailsProvider(config));
    final favoritePageBuilder = ref
        .watch(booruBuilderProvider(config))
        ?.favoritesPageBuilder;
    final extraData = EshuushuuExtraData.fromPassHash(config.passHash);
    final userId = extraData.userId;
    final isLoggedIn = loginDetails.hasLogin() && userId != null;

    return HomePageScaffold(
      mobileMenu: [
        if (isLoggedIn)
          SideMenuTile(
            icon: const KurumiIcon(KurumiIcons.profile),
            title: Text(context.t.profile.profile),
            onTap: () => goToEshuushuuUserDetailsPage(
              ref,
              userId: userId,
              username: config.login,
            ),
          ),
        if (favoritePageBuilder != null && isLoggedIn)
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
        if (isLoggedIn)
          HomeNavigationTile(
            value: 1,
            constraints: constraints,
            selectedIcon: KurumiIcons.profile.data,
            icon: KurumiIcons.profile.data,
            title: context.t.profile.profile,
          ),
        if (favoritePageBuilder != null && isLoggedIn)
          HomeNavigationTile(
            value: 2,
            constraints: constraints,
            selectedIcon: KurumiIcons.favorite.data,
            icon: KurumiIcons.favorite.data,
            title: context.t.profile.favorites,
          ),
      ],
      desktopViews: [
        if (isLoggedIn)
          EshuushuuUserDetailsPage(
            userId: userId,
            username: config.login,
          ),
        if (favoritePageBuilder != null && isLoggedIn)
          const EshuushuuFavoritesPage(),
      ],
    );
  }
}
