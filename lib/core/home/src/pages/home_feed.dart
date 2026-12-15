// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

// Project imports:
import '../../../../foundation/display.dart';
import '../../../announcements/widgets.dart';
import '../../../configs/config/providers.dart';
import '../../../posts/count/widgets.dart';
import '../../../posts/listing/providers.dart';
import '../../../posts/listing/widgets.dart';
import '../../../posts/post/types.dart';
import '../../../search/options/types.dart';
import '../../../search/queries/providers.dart';
import '../../../search/search/types.dart';
import '../../../search/selected_tags/providers.dart';
import '../../../search/selected_tags/types.dart';
import '../../../settings/providers.dart';
import '../widgets/home_search_bar.dart';

class HomeFeedSearch {
  const HomeFeedSearch({
    required this.selectedTags,
    required this.searchedQuery,
    required this.submit,
  });

  final SelectedTagController selectedTags;

  final ValueNotifier<String> searchedQuery;
  final VoidCallback submit;
}

class HomeFeed<T extends Post> extends ConsumerStatefulWidget {
  const HomeFeed({
    required this.fetcher,
    super.key,
    this.itemBuilder,
    this.scrollController,
    this.banners = const [],
    this.compactHeaderBuilder,
  });

  final PostsOrError<T> Function(
    SearchTagSet tags,
    int page, {
    PostFetchOptions? options,
  })
  fetcher;
  final IndexedSelectableWidgetBuilder<T>? itemBuilder;
  final AutoScrollController? scrollController;

  final List<Widget> banners;

  final Widget Function(BuildContext context, HomeFeedSearch search)?
  compactHeaderBuilder;

  @override
  ConsumerState<HomeFeed<T>> createState() => _HomeFeedState<T>();
}

class _HomeFeedState<T extends Post> extends ConsumerState<HomeFeed<T>> {
  final _searchedQuery = ValueNotifier('');
  final _options = SearchOptionsController();
  late final SelectedTagController _selectedTags;
  late SearchTagSet _submittedTags;
  PostGridController<T>? _posts;

  @override
  void initState() {
    super.initState();
    _selectedTags = SelectedTagController(
      language: ref.read(queryLanguageProvider(ref.readConfigAuth)),
    );
    _submittedTags = _selectedTags.tagSet.clone();
    _options.onLiveChange = _refresh;
  }

  @override
  void dispose() {
    _options.dispose();
    _searchedQuery.dispose();
    _selectedTags.dispose();
    super.dispose();
  }

  void _refresh() => _posts?.refresh();

  void _submit() {
    _submittedTags = _selectedTags.tagSet.clone();
    _options.submit();
    _refresh();
  }

  PostsOrError<T> _fetch(int page) => widget.fetcher(
    _submittedTags,
    page,
    // Resizing must not remove a file-domain restriction on the next page.
    options: _options.submitted.isEmpty
        ? null
        : PostFetchOptions(searchOptions: _options.submitted),
  );

  @override
  Widget build(BuildContext context) {
    final searchBarPosition = ref.watch(searchBarPositionProvider);
    final wide = context.isLargeScreen;
    final barOnTop = wide || searchBarPosition == SearchBarPosition.top;

    return PostScope<T>(
      fetcher: _fetch,
      builder: (context, posts) {
        _posts = posts;

        Widget searchBar({bool? primary}) => SliverHomeSearchBar(
          primary: primary,
          selectedTagController: _selectedTags,
          selectedTagString: _searchedQuery,
          optionsController: _options,
          onSearch: _submit,
        );

        return Column(
          children: [
            Expanded(
              child: PostGrid<T>(
                controller: posts,
                scrollController: widget.scrollController,
                itemBuilder: widget.itemBuilder,
                sliverHeaders: [
                  if (barOnTop) searchBar(),
                  const SliverAppAnnouncementBanner(),
                  ...widget.banners,
                  if (wide)
                    SliverResultHeader(
                      selectedTagString: _searchedQuery,
                      controller: posts,
                    )
                  else if (widget.compactHeaderBuilder case final builder?)
                    builder(
                      context,
                      HomeFeedSearch(
                        selectedTags: _selectedTags,
                        searchedQuery: _searchedQuery,
                        submit: _submit,
                      ),
                    ),
                ],
              ),
            ),
            if (!barOnTop) _BottomSearchBar(child: searchBar(primary: false)),
          ],
        );
      },
    );
  }
}

class _BottomSearchBar extends ConsumerWidget {
  const _BottomSearchBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectorPosition = ref.watch(
      settingsProvider.select((value) => value.booruConfigSelectorPosition),
    );

    return SafeArea(
      top: false,
      bottom: !selectorPosition.isBottom,
      child: SizedBox(
        height: kToolbarHeight,
        child: CustomScrollView(slivers: [child]),
      ),
    );
  }
}
