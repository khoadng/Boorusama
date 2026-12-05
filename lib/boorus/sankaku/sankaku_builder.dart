// Package imports:

// Project imports:
import '../../core/boorus/defaults/widgets.dart';
import '../../core/boorus/engine/types.dart';
import '../../core/configs/config/providers.dart';
import '../../core/configs/config/types.dart';
import '../../core/configs/create/widgets.dart';
import '../../core/configs/manage/widgets.dart';
import '../../core/downloads/filename/types.dart';
import '../../core/posts/details/widgets.dart';
import 'artists/widgets.dart';
import 'configs/widgets.dart';
import 'favorites/providers.dart';
import 'favorites/widgets.dart';
import 'home/widgets.dart';
import 'posts/types.dart';
import 'posts/widgets.dart';
import 'search/widgets.dart';

class SankakuBuilder extends BaseBooruBuilder {
  SankakuBuilder();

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
          customDownloadFileNameFormat: kBoorusamaCustomDownloadFileNameFormat,
        ),
        child: CreateSankakuConfigPage(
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
        child: CreateSankakuConfigPage(
          backgroundColor: backgroundColor,
          initialTab: initialTab,
        ),
      );

  @override
  HomePageBuilder get homePageBuilder =>
      (context) => const SankakuHomePage();

  @override
  SearchPageBuilder get searchPageBuilder =>
      (context, params) => SankakuSearchPage(params: params);

  @override
  PostDetailsPageBuilder get postDetailsPageBuilder => (context, payload) {
    return PostDetailsScope(
      initialIndex: payload.initialIndex,
      initialThumbnailUrl: payload.initialThumbnailUrl,
      feed: payload.feedOf<SankakuPost>(),
      dislclaimer: payload.dislclaimer,
      child: const DefaultPostDetailsPage<SankakuPost>(),
    );
  };

  @override
  ArtistPageBuilder? get artistPageBuilder =>
      (context, artistName) => SankakuArtistPage(
        artistName: artistName,
      );

  @override
  FavoritesPageBuilder? get favoritesPageBuilder =>
      (context) => const SankakuFavoritesPage();

  @override
  QuickFavoriteButtonBuilder get quickFavoriteButtonBuilder =>
      (context, ref, post) =>
          post is SankakuPost &&
              post.sankakuId != null &&
              ref.watch(sankakuCanFavoriteProvider(ref.watchConfigAuth))
          ? SankakuQuickFavoriteButton(post: post)
          : null;

  @override
  final postDetailsUIBuilder = kSankakuPostDetailsUIBuilder;
}
