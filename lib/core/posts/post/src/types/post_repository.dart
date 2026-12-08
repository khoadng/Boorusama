// Package imports:
import 'package:equatable/equatable.dart';
import 'package:foundation/foundation.dart';

// Project imports:
import '../../../../errors/types.dart';
import '../../../../search/options/types.dart';
import '../../../../search/queries/types.dart';
import '../../../../search/selected_tags/types.dart';
import 'post.dart';

class PostFetchOptions {
  const PostFetchOptions({
    this.cascadeRequest = true,
    this.useCursor = false,
    this.cursor,
    this.searchOptions,
  });

  final bool cascadeRequest;

  final bool useCursor;
  final int? cursor;
  final SearchOptionValues? searchOptions;

  static const defaults = PostFetchOptions();
  static const raw = PostFetchOptions(
    cascadeRequest: false,
  );
}

abstract class PostRepository<T extends Post> {
  PostsOrError<T> getPosts(
    String tags,
    int page, {
    int? limit,
    PostFetchOptions? options,
  });

  PostsOrError<T> getPostsFromController(
    SearchTagSet controller,
    int page, {
    int? limit,
    PostFetchOptions? options,
  });

  PostOrError<T> getPost(
    PostId id, {
    PostFetchOptions? options,
  });

  TagQueryComposer get tagComposer;
}

class PostResult<T extends Post> extends Equatable {
  const PostResult({
    required this.posts,
    required this.total,
    this.maxPage,
    this.nextCursor,
  });

  PostResult.empty()
    : posts = <T>[],
      total = 0,
      maxPage = null,
      nextCursor = null;

  PostResult<T> copyWith({
    List<T>? posts,
    int? Function()? total,
    int? Function()? maxPage,
    int? Function()? nextCursor,
  }) => PostResult(
    posts: posts ?? this.posts,
    total: total != null ? total() : this.total,
    maxPage: maxPage != null ? maxPage() : this.maxPage,
    nextCursor: nextCursor != null ? nextCursor() : this.nextCursor,
  );

  final List<T> posts;
  final int? total;
  final int? maxPage;
  final int? nextCursor;

  @override
  List<Object?> get props => [posts, total, maxPage, nextCursor];
}

extension PostResultX<T extends Post> on List<T> {
  PostResult<T> toResult({
    int? total,
    int? maxPage,
    int? nextCursor,
  }) => PostResult(
    posts: this,
    total: total,
    maxPage: maxPage,
    nextCursor: nextCursor,
  );
}

typedef PostFutureFetcher<T extends Post> = Future<PostResult<T>> Function(
  List<String> tags,
  int page, {
  int? limit,
  PostFetchOptions? options,
});

typedef PostSingleFutureFetcher<T extends Post> = Future<T?> Function(
  PostId id, {
  PostFetchOptions? options,
});

typedef PostFutureControllerFetcher<T extends Post> =
    Future<PostResult<T>> Function(
      SearchTagSet controller,
      int page, {
      int? limit,
      PostFetchOptions? options,
    });

typedef PostsOrErrorCore<T extends Post> =
    TaskEither<BooruError, PostResult<T>>;

typedef PostsOrError<T extends Post> = PostsOrErrorCore<T>;

typedef PostOrErrorCore<T extends Post> = TaskEither<BooruError, T?>;

typedef PostOrError<T extends Post> = PostOrErrorCore<T>;
