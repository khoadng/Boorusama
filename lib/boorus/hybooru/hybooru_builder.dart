// Project imports:
import '../../core/boorus/defaults/widgets.dart';
import '../../core/boorus/engine/types.dart';
import '../../core/configs/config/types.dart';
import '../../core/configs/create/widgets.dart';
import '../../core/posts/details/widgets.dart';
import 'posts/types.dart';
import 'posts/widgets.dart';
import 'search/widgets.dart';

class HybooruBuilder extends BaseBooruBuilder {
  HybooruBuilder();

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
        child: CreateAnonConfigPage(
          backgroundColor: backgroundColor,
        ),
      );

  @override
  SearchPageBuilder get searchPageBuilder =>
      (context, params) => HybooruSearchPage(params: params);

  @override
  PostDetailsPageBuilder get postDetailsPageBuilder => (context, payload) {
    return PostDetailsScope(
      initialIndex: payload.initialIndex,
      initialThumbnailUrl: payload.initialThumbnailUrl,
      feed: payload.feedOf<HybooruPost>(),
      dislclaimer: payload.dislclaimer,
      child: const DefaultPostDetailsPage<HybooruPost>(),
    );
  };

  @override
  final postDetailsUIBuilder = kHybooruPostDetailsUIBuilder;
}
