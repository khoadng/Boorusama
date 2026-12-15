// Package imports:
import 'package:flutter/foundation.dart';

// Project imports:
import 'post.dart';

const _kLoadMoreDistance = 5;

enum PostFeedLoadState { fixed, idle, loading, failed, exhausted }

abstract interface class PostFeed<T extends Post> implements Listenable {
  List<T> get posts;
  ValueNotifier<int?> get focusedPostId;
  PostFeedLoadState get loadState;
  int get page;
  void loadMore();
  void retryLoadMore();
  bool get canGoToNextPage;
  bool get canGoToPreviousPage;
  Future<void> jumpToPage(int page);
  Future<void> goToNextPage();
  Future<void> goToPreviousPage();
}

final class FixedPostFeed<T extends Post> extends ChangeNotifier
    implements PostFeed<T> {
  FixedPostFeed(List<T> posts) : posts = List.unmodifiable(posts);

  @override
  final List<T> posts;

  @override
  final focusedPostId = ValueNotifier<int?>(null);

  @override
  PostFeedLoadState get loadState => PostFeedLoadState.fixed;

  @override
  int get page => 1;

  @override
  void loadMore() {}

  @override
  void retryLoadMore() {}

  @override
  bool get canGoToNextPage => false;

  @override
  bool get canGoToPreviousPage => false;

  @override
  Future<void> jumpToPage(int page) async {}

  @override
  Future<void> goToNextPage() async {}

  @override
  Future<void> goToPreviousPage() async {}
}

extension PostListFollowX<T extends Post> on List<T> {
  int? indexToFollow(List<T> next, int postId) {
    final unchanged =
        next.length == length && indexed.every((e) => next[e.$1].id == e.$2.id);
    if (unchanged) return null;

    return switch (next.indexWhere((post) => post.id == postId)) {
      -1 => null,
      final index => index,
    };
  }
}

extension PostFeedLoadMoreX on PostFeed<Post> {
  void loadMoreNear({required int index, required int length}) {
    if (loadState == PostFeedLoadState.idle &&
        length - index <= _kLoadMoreDistance) {
      loadMore();
    }
  }
}

extension PostFeedCastX on PostFeed<Post> {
  PostFeed<R> cast<R extends Post>() => switch (this) {
    final PostFeed<R> feed => feed,
    _ => _CastPostFeed<R>(this),
  };
}

@immutable
final class _CastPostFeed<R extends Post> implements PostFeed<R> {
  const _CastPostFeed(this._source);

  final PostFeed<Post> _source;

  @override
  List<R> get posts => _source.posts.cast<R>();

  @override
  ValueNotifier<int?> get focusedPostId => _source.focusedPostId;

  @override
  PostFeedLoadState get loadState => _source.loadState;

  @override
  int get page => _source.page;

  @override
  void loadMore() => _source.loadMore();

  @override
  void retryLoadMore() => _source.retryLoadMore();

  @override
  bool get canGoToNextPage => _source.canGoToNextPage;

  @override
  bool get canGoToPreviousPage => _source.canGoToPreviousPage;

  @override
  Future<void> jumpToPage(int page) => _source.jumpToPage(page);

  @override
  Future<void> goToNextPage() => _source.goToNextPage();

  @override
  Future<void> goToPreviousPage() => _source.goToPreviousPage();

  @override
  void addListener(VoidCallback listener) => _source.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _source.removeListener(listener);

  @override
  bool operator ==(Object other) =>
      other is _CastPostFeed<R> && identical(other._source, _source);

  @override
  int get hashCode => Object.hash(R, identityHashCode(_source));
}
