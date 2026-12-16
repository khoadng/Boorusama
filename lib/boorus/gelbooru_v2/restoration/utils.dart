// Project imports:
import '../../../core/posts/position/types.dart';

String buildIdContinuationQuery(PaginationSnapshot snapshot) {
  final tags = snapshot.tags.trim();
  final newerPosts = buildNewerPostsQuery('${snapshot.targetId}');
  return tags.isEmpty ? newerPosts : '$tags $newerPosts';
}

String buildNewerPostsQuery(String sitePostId) =>
    'id:>=$sitePostId sort:id:asc';
