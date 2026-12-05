// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../../foundation/display.dart';
import '../../../../configs/config/types.dart';
import '../../../../router.dart';
import '../../../listing/providers.dart';
import '../../../post/types.dart';
import 'details_route_context.dart';

void goToPostDetailsPageFromPosts<T extends Post>({
  required WidgetRef ref,
  required List<T> posts,
  required int initialIndex,
  required String? initialThumbnailUrl,
}) => goToPostDetailsPageCore(
  ref: ref,
  feed: FixedPostFeed(posts),
  initialIndex: initialIndex,
  initialThumbnailUrl: initialThumbnailUrl,
  hero: false,
);

void goToPostDetailsPageFromController<T extends Post>({
  required WidgetRef ref,
  required int initialIndex,
  required PostGridController<T> controller,
  required String? initialThumbnailUrl,
}) => goToPostDetailsPageCore(
  ref: ref,
  feed: controller,
  initialIndex: initialIndex,
  initialThumbnailUrl: initialThumbnailUrl,
  hero: true,
);

void goToPostDetailsPageCore<T extends Post>({
  required WidgetRef ref,
  required PostFeed<T> feed,
  required int initialIndex,
  required bool hero,
  required String? initialThumbnailUrl,
}) {
  ref.router.push(
    Uri(
      path: '/details',
    ).toString(),
    extra: DetailsRouteContext(
      initialIndex: initialIndex,
      feed: feed,
      isDesktop: ref.context.isLargeScreen,
      hero: hero,
      initialThumbnailUrl: initialThumbnailUrl,
      configSearch: null,
    ),
  );
}

void goToSinglePostDetailsPage<T extends Post>({
  required WidgetRef ref,
  required PostId postId,
  required BooruConfigSearch configSearch,
}) {
  ref.router.push(
    Uri(
      path: '/posts/$postId',
    ).toString(),
    extra: DetailsRouteContext(
      initialIndex: 0,
      feed: FixedPostFeed(<T>[]),
      isDesktop: ref.context.isLargeScreen,
      hero: false,
      initialThumbnailUrl: null,
      configSearch: configSearch,
    ),
  );
}
