// Project imports:
import '../../../../search/selected_tags/types.dart';
import '../../../filter/types.dart';
import '../types/post.dart';
import '../types/post_repository.dart';

extension PostRepositoryX<T extends Post> on PostRepository<T> {
  Future<PostResult<T>> getPostsFromTagsOrEmpty(
    String tags, {
    int? limit,
    int page = 1,
    PostFetchOptions? options,
  }) =>
      getPosts(
        tags,
        page,
        limit: limit,
        options: options,
      ).run().then(
        (value) => value.fold(
          (l) => PostResult.empty(),
          (r) => r,
        ),
      );

  Future<List<T>> getPostsFromTagsWithBlacklist({
    required String tags,
    required Future<Set<String>> blacklist,
    int page = 1,
    int? hardLimit,
    int? softLimit,
    PostFetchOptions? options,
  }) async => _withBlacklist(
    await getPostsFromTagsOrEmpty(
      tags,
      page: page,
      limit: hardLimit,
      options: options,
    ),
    blacklist: blacklist,
    softLimit: softLimit,
  );

  Future<List<T>> getPostsFromTagWithBlacklist({
    required String? tag,
    required Future<Set<String>> blacklist,
    int page = 1,
    int? hardLimit,
    int? softLimit = 30,
    PostFetchOptions? options,
  }) async {
    if (tag == null) return [];

    return _withBlacklist(
      await getPostsFromController(
        SearchTagSet.fromList([tag]),
        page,
        limit: hardLimit,
        options: options,
      ).run().then(
        (value) => value.fold(
          (l) => PostResult.empty(),
          (r) => r,
        ),
      ),
      blacklist: blacklist,
      softLimit: softLimit,
    );
  }

  Future<List<T>> _withBlacklist(
    PostResult<T> result, {
    required Future<Set<String>> blacklist,
    required int? softLimit,
  }) async {
    final posts = switch (softLimit) {
      null => result.posts,
      final limit => result.posts.take(limit).toList(),
    };

    return filterTags(
      posts.where((e) => !e.isFlash).toList(),
      await blacklist,
    );
  }
}
