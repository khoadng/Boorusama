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
      destinations: [
        HomeDestination(
          id: 'popular',
          icon: KurumiIcons.explore,
          label: (context) => context.t.explore.popular,
          page: (_) => const MoebooruPopularPage(),
          open: (context, _) => Navigator.of(context).push(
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
        HomeDestination(
          id: 'hot',
          icon: KurumiIcons.popular,
          label: (context) => context.t.explore.hot,
          page: (_) => const MoebooruPopularRecentPage(),
          open: (context, _) => Navigator.of(context).push(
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
        if (favoritesPageBuilder case final builder?
            when loginDetails.hasLogin())
          HomeDestination(
            id: 'favorites',
            icon: KurumiIcons.favorite,
            label: (context) => context.t.profile.favorites,
            page: builder,
            open: (_, ref) => goToFavoritesPage(ref),
          ),
      ],
    );
  }
}
