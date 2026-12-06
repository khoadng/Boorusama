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
      destinations: [
        HomeDestination(
          id: 'top',
          icon: KurumiIcons.explore,
          label: (context) => context.t.explore.top,
          page: (_) => const AnimePicturesTopPage(),
          open: (context, _) => Navigator.of(context).push(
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
          HomeDestination(
            id: 'favorites',
            icon: KurumiIcons.favorite,
            label: (context) => context.t.profile.favorites,
            page: (_) => const AnimePicturesCurrentUserIdScope(
              child: AnimePicturesFavoritesPage(),
            ),
            open: (_, ref) => goToFavoritesPage(ref),
          ),
      ],
    );
  }
}
