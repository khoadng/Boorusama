// Flutter imports:
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/posts/post/types.dart';

import '../../../support/fakes/test_post.dart';

void main() {
  final followCases = [
    (name: 'more posts are added after it', next: [1, 2, 3, 4], index: 1),
    (name: 'a post before it is removed', next: [2, 3], index: 0),
    (name: 'posts are added before it', next: [9, 8, 1, 2, 3], index: 3),
    (name: 'it is removed', next: [1, 3], index: null),
    (name: 'nothing changed', next: [1, 2, 3], index: null),
  ];

  for (final c in followCases) {
    test(
      c.index == null
          ? 'the viewer keeps its posts when ${c.name}'
          : 'the viewer follows the current post to ${c.index} when ${c.name}',
      () {
        final current = testPostRange(1, 3);
        final next = [for (final id in c.next) TestPost(id: id)];

        expect(current.indexToFollow(next, 2), c.index);
      },
    );
  }

  final loadMoreCases = [
    (
      name: 'six posts from the end',
      index: 4,
      state: PostFeedLoadState.idle,
      loads: false,
    ),
    (
      name: 'five posts from the end',
      index: 5,
      state: PostFeedLoadState.idle,
      loads: true,
    ),
    (
      name: 'on the last post',
      index: 9,
      state: PostFeedLoadState.idle,
      loads: true,
    ),
    (
      name: 'near the end while a page is loading',
      index: 9,
      state: PostFeedLoadState.loading,
      loads: false,
    ),
    (
      name: 'near the end after a page failed',
      index: 9,
      state: PostFeedLoadState.failed,
      loads: false,
    ),
    (
      name: 'near the end when nothing is left',
      index: 9,
      state: PostFeedLoadState.exhausted,
      loads: false,
    ),
    (
      name: 'near the end of a fixed list',
      index: 9,
      state: PostFeedLoadState.fixed,
      loads: false,
    ),
  ];

  for (final c in loadMoreCases) {
    test(
      '${c.loads ? 'asks' : 'does not ask'} for more posts ${c.name}',
      () {
        final feed = _MutableFeed(testPostRange(1, 10))..loadState = c.state;

        feed.loadMoreNear(index: c.index, length: 10);

        expect(feed.loadMoreCalls, c.loads ? 1 : 0);
      },
    );
  }

  test('a typed view follows the posts and changes of its source feed', () {
    final source = _MutableFeed(testPostRange(1, 2));
    final typed = source.cast<TestPost>();
    var notified = 0;
    typed.addListener(() => notified++);

    source.replace(testPostRange(1, 3));

    expect(typed.posts, isA<List<TestPost>>());
    expect(typed.posts.map((p) => p.id), [1, 2, 3]);
    expect(notified, 1);
  });

  test('a typed view shares the current post of its source feed', () {
    final source = _MutableFeed(testPostRange(1, 2));

    source.cast<TestPost>().focusedPostId.value = 2;

    expect(source.focusedPostId.value, 2);
  });

  test('typed views of the same feed are equal', () {
    final source = _MutableFeed(testPostRange(1, 2));

    expect(source.cast<TestPost>(), source.cast<TestPost>());
    expect(
      source.cast<TestPost>(),
      isNot(_MutableFeed(testPostRange(1, 2)).cast<TestPost>()),
    );
  });
}

final class _MutableFeed extends ChangeNotifier implements PostFeed<Post> {
  _MutableFeed(this.posts);

  @override
  List<Post> posts;

  @override
  final focusedPostId = ValueNotifier<int?>(null);

  @override
  var loadState = PostFeedLoadState.idle;

  @override
  int get page => 1;

  var loadMoreCalls = 0;

  @override
  void loadMore() => loadMoreCalls++;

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

  void replace(List<Post> next) {
    posts = next;
    notifyListeners();
  }
}
