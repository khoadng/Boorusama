// Project imports:
import '../../boorus/booru/types.dart';
import '../../posts/post/types.dart';
import 'types.dart';

extension ResolveDownload on DownloadFileUrlExtractor {
  Future<ResolvedDownloadMedia?> resolveDownload({
    required Post post,
    required BooruType booru,
    required String quality,
    DownloadSource? source,
  }) async {
    final data = switch (source) {
      DownloadSource(:final url, :final quality, :final fileSize)
          when url.isNotEmpty =>
        DownloadUrlData.urlOnly(url, quality: quality, fileSize: fileSize),
      _ => await getDownloadFileUrl(
        post: post,
        quality: source?.quality ?? quality,
      ),
    };
    if (data == null || data.url.trim().isEmpty) return null;
    return ResolvedDownloadMedia.fromPost(post, data, booru: booru);
  }
}
