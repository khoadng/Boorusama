// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';

// Project imports:
import '../../../core/configs/config/providers.dart';
import '../../../core/home/widgets.dart';
import '../../../core/posts/favorites/routes.dart';
import '../configs/providers.dart';
import '../favorites/widgets.dart';
import '../pools/routes.dart';
import '../pools/widgets.dart';

class SzurubooruHomePage extends ConsumerWidget {
  const SzurubooruHomePage({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigAuth;
    final loginDetails = ref.watch(szurubooruLoginDetailsProvider(config));

    return HomePageScaffold(
      destinations: [
        HomeDestination(
          id: 'pools',
          icon: KurumiIcons.album,
          label: (context) => context.t.pool.pools,
          page: (_) => const SzurubooruPoolPage(),
          open: (_, ref) => goToSzurubooruPoolPage(ref),
        ),
        if (loginDetails.hasLogin())
          HomeDestination(
            id: 'favorites',
            icon: KurumiIcons.favorite,
            label: (context) => context.t.profile.favorites,
            page: (_) => const SzurubooruFavoritesPage(),
            open: (_, ref) => goToFavoritesPage(ref),
          ),
      ],
    );
  }
}
