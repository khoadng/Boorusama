// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/home/widgets.dart';
import '../../../core/posts/favorites/routes.dart';
import '../favorites/widgets.dart';

class HydrusHomePage extends ConsumerWidget {
  const HydrusHomePage({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HomePageScaffold(
      destinations: [
        HomeDestination(
          id: 'favorites',
          icon: KurumiIcons.favorite,
          label: (context) => context.t.profile.favorites,
          page: (_) => const HydrusFavoritesPage(),
          open: (_, ref) => goToFavoritesPage(ref),
        ),
      ],
    );
  }
}
