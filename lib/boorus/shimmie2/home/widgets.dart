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
import '../extensions/page.dart';
import '../extensions/routes.dart';
import '../favorites/providers.dart';
import '../favorites/widgets.dart';

class Shimmie2HomePage extends ConsumerStatefulWidget {
  const Shimmie2HomePage({
    super.key,
  });

  @override
  ConsumerState<Shimmie2HomePage> createState() => _Shimmie2HomePageState();
}

class _Shimmie2HomePageState extends ConsumerState<Shimmie2HomePage> {
  @override
  Widget build(BuildContext context) {
    final config = ref.watchConfigAuth;

    final favoritePageBuilder = ref
        .watch(booruBuilderProvider(config))
        ?.favoritesPageBuilder;
    final canFavorite = switch (ref.watch(
      shimmie2CanFavoriteProvider(config),
    )) {
      AsyncData(value: true) => true,
      _ => false,
    };

    return HomePageScaffold(
      destinations: [
        if (favoritePageBuilder != null && canFavorite)
          HomeDestination(
            id: 'favorites',
            icon: KurumiIcons.favorite,
            label: (context) => context.t.profile.favorites,
            page: (_) => const Shimmie2FavoritesPage(),
            open: (_, ref) => goToFavoritesPage(ref),
          ),
        HomeDestination(
          id: 'extensions',
          icon: KurumiIcons.extension,
          label: (context) => context.t.shimmie2.extension.title,
          page: (_) => const Shimmie2ExtensionsPage(),
          open: (_, ref) => goToShimmie2ExtensionsPage(ref),
        ),
      ],
    );
  }
}
