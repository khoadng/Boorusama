// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../../../../configs/config/types.dart';
import '../../../post/types.dart';

class DetailsRouteContext<T extends Post> extends Equatable {
  const DetailsRouteContext({
    required this.initialIndex,
    required this.feed,
    required this.isDesktop,
    required this.hero,
    required this.initialThumbnailUrl,
    required this.configSearch,
    this.dislclaimer,
  });

  DetailsRouteContext<T> copyWith({
    int? initialIndex,
    bool? isDesktop,
  }) {
    return DetailsRouteContext<T>(
      initialIndex: initialIndex ?? this.initialIndex,
      feed: feed,
      isDesktop: isDesktop ?? this.isDesktop,
      hero: hero,
      initialThumbnailUrl: initialThumbnailUrl,
      dislclaimer: dislclaimer,
      configSearch: configSearch,
    );
  }

  final int initialIndex;
  final PostFeed<T> feed;
  final bool isDesktop;
  final bool hero;
  final String? initialThumbnailUrl;
  final String? dislclaimer;
  final BooruConfigSearch? configSearch;

  PostFeed<R> feedOf<R extends Post>() => feed.cast<R>();

  @override
  List<Object?> get props => [
    initialIndex,
    feed,
    isDesktop,
    hero,
    initialThumbnailUrl,
    dislclaimer,
  ];
}
