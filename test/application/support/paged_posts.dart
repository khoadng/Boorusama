import 'package:boorusama/boorus/nozomi/posts/types.dart';

NozomiPost testPagedPost(
  int id, {
  int pageCount = 30,
  int pageIndex = 0,
  Set<int> videoPages = const {},
  Set<String> tags = const {},
}) => NozomiPost.fromPages(
  id: id,
  pages: [
    for (var i = 0; i < pageCount; i++)
      NozomiPostPage(
        thumbnailUrl: 'https://headless.booru.test/pages/$id/$i/thumb.png',
        sampleUrl: 'https://headless.booru.test/pages/$id/$i/sample.png',
        originalUrl:
            'https://headless.booru.test/pages/$id/$i/original.${videoPages.contains(i) ? 'mp4' : 'png'}',
        format: videoPages.contains(i) ? 'mp4' : 'png',
        md5: 'page-$id-$i',
        width: 600,
        height: 800,
        isVideo: videoPages.contains(i),
        thumbnailAspectRatio: 0.75,
        sampleAspectRatio: 0.75,
        originalAspectRatio: 0.75,
      ),
  ],
  pageIndex: pageIndex,
  tags: tags,
  isTranslated: false,
  createdAt: null,
  metadata: null,
  artistTagSet: const {},
  characterTagSet: const {},
  copyrightTagSet: const {},
);
