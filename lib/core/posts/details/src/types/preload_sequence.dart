// Package imports:
import 'package:foundation/foundation.dart';

// Project imports:
import '../../../post/types.dart';

class PreloadSequence<T extends Post> {
  factory PreloadSequence.around({
    required List<T> posts,
    required int postIndex,
    required int Function(T post) selectedPageOf,
  }) {
    final current = posts.getOrNull(postIndex);

    return PreloadSequence._(
      posts: posts,
      postIndex: postIndex,
      current: current,
      currentIndex: switch (current) {
        final post? => postIndex + selectedPageOf(post),
        null => postIndex,
      },
      selectedPageOf: selectedPageOf,
    );
  }

  const PreloadSequence._({
    required List<T> posts,
    required int postIndex,
    required T? current,
    required this.currentIndex,
    required int Function(T post) selectedPageOf,
  }) : _posts = posts,
       _postIndex = postIndex,
       _current = current,
       _selectedPageOf = selectedPageOf;

  final List<T> _posts;
  final int _postIndex;
  final T? _current;
  final int Function(T post) _selectedPageOf;
  final int currentIndex;

  int get _currentPageCount => _current?.pageCount ?? 1;

  int get length => _posts.length + _currentPageCount - 1;

  T itemAt(int index) => switch ((index, _current)) {
    (final i, _) when i < _postIndex => _resolve(_posts[i]),
    (final i, final current?) when i < _postIndex + _currentPageCount =>
      postPageAt(current, i - _postIndex),
    (final i, _) => _resolve(_posts[i - _currentPageCount + 1]),
  };

  T _resolve(T post) => postPageAt(post, _selectedPageOf(post));
}

class PreloadPosition {
  int? _post;
  int? _image;
  var _value = 0;

  ({int? previous, int current}) moveTo({
    required int post,
    required int image,
  }) {
    final previous = switch (_post) {
      null => null,
      _ => _value,
    };

    _value += switch ((_post, _image)) {
      (final p?, _) when p != post => post - p,
      (_, final i?) => image - i,
      _ => 0,
    };
    _post = post;
    _image = image;

    return (previous: previous, current: _value);
  }
}
