// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import '../../../core/configs/config/types.dart';
import '../../../core/tags/autocompletes/types.dart';
import '../../../core/tags/local/providers.dart';
import '../../../core/tags/metatag/types.dart';
import '../../../core/tags/tag/types.dart';
import '../../../foundation/riverpod/riverpod.dart';
import '../client_provider.dart';
import 'metatags.dart';
import 'parser.dart';
import '../../../core/tags/metatag/widgets.dart';

final hybooruTagsFromIdProvider = FutureProvider.autoDispose
    .family<List<Tag>, (BooruConfigAuth, int)>(
      (ref, params) async {
        ref.cacheFor(const Duration(minutes: 5));

        final (config, id) = params;
        final client = ref.watch(hybooruClientProvider(config));

        final data = await client.getTagsFromPostId(postId: id);

        return data.map(tagDtoToTag).toList();
      },
    );

final hybooruTagExtractorProvider =
    Provider.family<TagExtractor, BooruConfigAuth>(
      (ref, config) {
        return TagExtractorBuilder(
          siteHost: config.url,
          tagCache: ref.watch(tagCacheRepositoryProvider.future),
          sorter: TagSorter.defaults(),
          fetcher: (post, options) async {
            final tags = await ref.read(
              hybooruTagsFromIdProvider((config, post.id)).future,
            );

            return tags;
          },
        );
      },
    );

final hybooruAutocompleteRepoProvider =
    Provider.family<AutocompleteRepository, BooruConfigAuth>(
      (ref, config) {
        final client = ref.watch(hybooruClientProvider(config));

        return AutocompleteRepositoryBuilder(
          autocomplete: (query) async {
            final tags = await client.getAutocomplete(query: query.text);

            return tags.map(autocompleteDtoToAutocompleteData).toList();
          },
        );
      },
    );

final hybooruMetatagExtractorProvider = Provider<MetatagExtractor>(
  (ref) => DefaultMetatagExtractor(metatags: Set.unmodifiable(hybooruMetatags)),
);

final hybooruQueryMatcherProvider = Provider<TextMatcher>(
  (ref) => MetatagQueryMatcher(
    MetatagHighlighter.colon(hybooruMetatags),
  ),
);
