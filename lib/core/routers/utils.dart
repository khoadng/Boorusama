// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../boorus/engine/providers.dart';
import '../comments/routes.dart';
import '../configs/config/providers.dart';
import '../posts/post/types.dart';
import '../router.dart';

void goToHomePage(WidgetRef ref) {
  ref.router.go('/');
}

void goToArtistPage(
  WidgetRef ref,
  String? artistName,
) {
  if (artistName == null) return;

  ref.router.push(
    Uri(
      path: '/artists',
      queryParameters: {
        kArtistNameKey: artistName,
      },
    ).toString(),
  );
}

void goToCharacterPage(WidgetRef ref, String character) {
  if (character.isEmpty) return;

  ref.router.push(
    Uri(
      path: '/characters',
      queryParameters: {
        kCharacterNameKey: character,
      },
    ).toString(),
  );
}

void goToCommentPage(BuildContext context, WidgetRef ref, Post post) {
  final builder = ref
      .read(booruBuilderProvider(ref.watchConfigAuth))
      ?.commentPageBuilder;

  if (builder == null) return;

  showCommentPage(
    context,
    settings: const RouteSettings(
      name: RouterPageConstant.comment,
    ),
    builder: (_, useAppBar) => builder(context, useAppBar, post),
  );
}
