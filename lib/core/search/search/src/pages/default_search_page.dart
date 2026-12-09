// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../../posts/post/providers.dart';
import '../../../../posts/post/types.dart';
import '../../../options/types.dart';
import '../../../syntax/providers.dart';
import '../routes/params.dart';
import '../widgets/search_page_scaffold.dart';

class DefaultSearchPage extends ConsumerStatefulWidget {
  const DefaultSearchPage({
    required this.params,
    super.key,
  });

  final SearchParams params;

  @override
  ConsumerState<DefaultSearchPage> createState() => _DefaultSearchPageState();
}

class _DefaultSearchPageState extends ConsumerState<DefaultSearchPage> {
  late final _options = SearchOptionsController()
    ..restore(widget.params.options);

  @override
  void dispose() {
    _options.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final postRepo = ref.watch(postRepoProvider(ref.watchConfigSearch));

    return SearchPageScaffold(
      params: widget.params,
      optionsController: _options,
      textMatchers: [?ref.watch(queryMatcherProvider(ref.watchConfigAuth))],
      fetcher: (page, controler) => postRepo.getPostsFromController(
        controler.tagSet,
        page,
        options: PostFetchOptions(searchOptions: _options.value),
      ),
    );
  }
}
