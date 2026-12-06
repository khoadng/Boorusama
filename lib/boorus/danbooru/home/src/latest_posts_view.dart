// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

// Project imports:
import '../../../../core/configs/config/providers.dart';
import '../../../../core/home/widgets.dart';
import '../../../../core/posts/listing/widgets.dart';
import '../../../../core/search/selected_tags/types.dart';
import '../../../../core/tags/tag/types.dart';
import '../../dmails/widgets.dart';
import '../../posts/listing/widgets.dart';
import '../../posts/post/providers.dart';
import '../../posts/post/types.dart';
import '../../tags/user_metatags/providers.dart';
import 'most_search_tag_list.dart';

class LatestView extends ConsumerStatefulWidget {
  const LatestView({
    super.key,
  });

  @override
  ConsumerState<LatestView> createState() => _LatestViewState();
}

class _LatestViewState extends ConsumerState<LatestView> {
  final _autoScrollController = AutoScrollController();

  @override
  void dispose() {
    _autoScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watchConfigSearch;
    final postRepo = ref.watch(danbooruPostRepoProvider(config));
    final metatagExtractor = ref.watch(
      danbooruMetatagExtractorProvider(config.auth),
    );

    return HomeFeed<DanbooruPost>(
      fetcher: postRepo.getPostsFromController,
      scrollController: _autoScrollController,
      itemBuilder: (context, index, scrollController, hero) =>
          DanbooruPostListingContextMenu(
            index: index,
            controller: PostScope.of<DanbooruPost>(context),
            child: DefaultDanbooruImageGridItem(
              index: index,
              autoScrollController: scrollController,
              controller: PostScope.of<DanbooruPost>(context),
            ),
          ),
      banners: const [SliverUnreadMailsBanner()],
      compactHeaderBuilder: (context, search) => SliverToBoxAdapter(
        child: ValueListenableBuilder<String>(
          valueListenable: search.searchedQuery,
          builder: (context, value, child) => MostSearchTagList(
            selected: value,
            onSelected: (tag, selected) {
              search.searchedQuery.value = selected ? tag.rawName : '';
              search.selectedTags.clear();
              if (selected) {
                search.selectedTags.addTag(
                  TagSearchItem.fromString(
                    tag.rawName,
                    extractor: metatagExtractor,
                  ),
                );
              }
              search.posts.refresh();
              _autoScrollController.jumpTo(0);
            },
          ),
        ),
      ),
    );
  }
}
