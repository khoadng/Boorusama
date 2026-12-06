// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/configs/config/providers.dart';
import '../../../core/home/widgets.dart';
import '../../../core/posts/favorites/routes.dart';
import '../favorites/widgets.dart';

class SankakuHomePage extends ConsumerWidget {
  const SankakuHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigAuth;

    return HomePageScaffold(
      destinations: [
        if (config.login != null)
          HomeDestination(
            id: 'favorites',
            icon: KurumiIcons.favorite,
            label: (context) => context.t.profile.favorites,
            page: (_) => const SankakuFavoritesPage(),
            open: (_, ref) => goToFavoritesPage(ref),
          ),
      ],
    );
  }
}
