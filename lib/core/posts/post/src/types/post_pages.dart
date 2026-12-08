// Project imports:
import 'post.dart';

abstract interface class PostPages<T extends Post> {
  int get pageCount;
  int get pageIndex;
  T pageAt(int index);
}

extension PostPagesX on Post {
  int get pageCount => switch (this) {
    final PostPages p when p.pageCount > 1 => p.pageCount,
    _ => 1,
  };

  int get pageIndex => switch (this) {
    final PostPages p => p.pageIndex,
    _ => 0,
  };

  bool get hasPages => pageCount > 1;

  List<Post> get allPages => switch (this) {
    final PostPages p when p.pageCount > 1 => [
      for (var i = 0; i < p.pageCount; i++) p.pageAt(i),
    ],
    _ => [this],
  };
}

T postPageAt<T extends Post>(T post, int index) => switch (post) {
  final PostPages<T> p when index != p.pageIndex && p.pageCount > 1 => p.pageAt(
    index.clamp(0, p.pageCount - 1),
  ),
  _ => post,
};
