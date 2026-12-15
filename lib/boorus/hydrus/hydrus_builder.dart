// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';

// Project imports:
import '../../../core/configs/create/widgets.dart';
import '../../core/boorus/defaults/widgets.dart';
import '../../core/boorus/engine/types.dart';
import '../../core/configs/auth/widgets.dart';
import '../../core/configs/config/providers.dart';
import '../../core/configs/config/types.dart';
import '../../core/configs/manage/widgets.dart';
import '../../core/configs/network/widgets.dart';
import '../../core/posts/details/widgets.dart';
import 'configs/widgets.dart';
import 'favorites/providers.dart';
import 'favorites/widgets.dart';
import 'home/widgets.dart';
import 'posts/types.dart';
import 'posts/widgets.dart';
import 'search/providers.dart';
import 'search/types.dart';

class HydrusBuilder extends BaseBooruBuilder {
  HydrusBuilder();

  @override
  CreateConfigPageBuilder get createConfigPageBuilder =>
      (
        context,
        id, {
        backgroundColor,
      }) => CreateBooruConfigScope(
        id: id,
        config: BooruConfig.defaultConfig(
          booruType: id.booruType,
          url: id.url,
          customDownloadFileNameFormat: null,
        ),
        child: CreateHydrusConfigPage(
          backgroundColor: backgroundColor,
        ),
      );

  @override
  UpdateConfigPageBuilder get updateConfigPageBuilder =>
      (
        context,
        id, {
        backgroundColor,
        initialTab,
      }) => UpdateBooruConfigScope(
        id: id,
        child: CreateHydrusConfigPage(
          backgroundColor: backgroundColor,
          initialTab: initialTab,
        ),
      );

  @override
  PostDetailsPageBuilder get postDetailsPageBuilder => (context, payload) {
    return PostDetailsScope(
      initialIndex: payload.initialIndex,
      initialThumbnailUrl: payload.initialThumbnailUrl,
      feed: payload.feedOf<HydrusPost>(),
      dislclaimer: payload.dislclaimer,
      child: const DefaultPostDetailsPage<HydrusPost>(),
    );
  };

  @override
  FavoritesPageBuilder? get favoritesPageBuilder =>
      (context) => const HydrusFavoritesPage();

  @override
  HomePageBuilder get homePageBuilder =>
      (context) => const HydrusHomePage();

  @override
  SearchOptionDefinitionsBuilder get searchOptionDefinitionsBuilder =>
      (context, ref, values) {
        final domains = ref.watch(
          hydrusFileDomainsProvider(ref.watchConfigAuth),
        );
        return hydrusSearchOptionDefinitions(
          values,
          t: context.t,
          fileDomains: domains.hasError ? const [] : domains.valueOrNull,
        );
      };

  @override
  QuickFavoriteButtonBuilder get quickFavoriteButtonBuilder =>
      (context, ref, post) =>
          (ref
                  .watch(hydrusCanFavoriteProvider(ref.watchConfigAuth))
                  .valueOrNull ??
              false)
          ? HydrusQuickFavoriteButton(
              post: post,
            )
          : null;

  @override
  final postDetailsUIBuilder = kHydrusPostDetailsUIBuilder;

  @override
  CreateUnknownBooruWidgetsBuilder get unknownBooruWidgetsBuilder =>
      (context) => const UnknownBooruWidgetsBuilder(
        httpProtocolField: HttpProtocolOptionTile(),
        skipCertField: SkipCertificateVerificationTile(),
        apiKeyField: DefaultBooruApiKeyField(),
        credentialsNeeded: true,
        submitButton: HydrusUnknownBooruSubmitButton(),
      );
}
