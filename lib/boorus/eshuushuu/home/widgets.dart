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
      destinations: [
        if (isLoggedIn) ...[
          HomeDestination(
            id: 'profile',
            icon: KurumiIcons.profile,
            label: (context) => context.t.profile.profile,
            page: (_) => EshuushuuUserDetailsPage(
              userId: userId,
              username: config.login,
            ),
            open: (_, ref) => goToEshuushuuUserDetailsPage(
              ref,
              userId: userId,
              username: config.login,
            ),
          ),
          if (favoritePageBuilder != null)
            HomeDestination(
              id: 'favorites',
              icon: KurumiIcons.favorite,
              label: (context) => context.t.profile.favorites,
              page: (_) => const EshuushuuFavoritesPage(),
              open: (_, ref) => goToFavoritesPage(ref),
            ),
        ],
      ],
    );
  }
}
