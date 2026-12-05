// Package imports:
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import '../../../core/configs/config/types.dart';
import '../../../core/search/queries/types.dart';
import '../../../core/tags/autocompletes/types.dart';
import '../../../core/tags/categories/types.dart';
import '../../../core/tags/local/providers.dart';
import '../../../core/tags/metatag/types.dart';
import '../../../core/tags/tag/types.dart';
import '../../../core/themes/colors/types.dart';
import '../client_provider.dart';
import '../posts/types.dart';
import 'metatags.dart';
import 'query_composer.dart';
import '../../../core/tags/metatag/widgets.dart';

final szurubooruAutocompleteRepoProvider =
    Provider.family<AutocompleteRepository, BooruConfigAuth>(
      (ref, config) {
        final client = ref.watch(szurubooruClientProvider(config));

        return AutocompleteRepositoryBuilder(
          autocomplete: (query) async {
            final tags = await client.autocomplete(query: query.text);

            final categories = await ref.read(
              szurubooruTagCategoriesProvider(config).future,
            );

            return tags
                .map(
                  (e) => AutocompleteData(
                    label:
                        e.names?.firstOrNull?.toLowerCase().replaceAll(
                          '_',
                          ' ',
                        ) ??
                        '???',
                    value: e.names?.firstOrNull?.toLowerCase() ?? '???',
                    category: categories
                        .firstWhereOrNull(
                          (element) => element.name == e.category,
                        )
                        ?.name,
                    postCount: e.usages,
                  ),
                )
                .toList();
          },
        );
      },
    );

final szurubooruTagCategoriesProvider =
    FutureProvider.family<List<TagCategory>, BooruConfigAuth>(
      (ref, config) async {
        final client = ref.read(szurubooruClientProvider(config));

        final categories = await client.getTagCategories();

        return categories
            .mapIndexed(
              (index, e) => TagCategory(
                id: index,
                name: e.name ?? '???',
                order: e.order,
                darkColor: ColorUtils.hexToColor(e.color),
                lightColor: ColorUtils.hexToColor(e.color),
              ),
            )
            .toList();
      },
    );

final szurubooruTagQueryComposerProvider =
    Provider.family<TagQueryComposer, BooruConfigSearch>(
      (ref, config) => SzurubooruTagQueryComposer(config: config),
    );

final szurubooruTagExtractorProvider =
    Provider.family<TagExtractor, BooruConfigAuth>(
      (ref, config) {
        return TagExtractorBuilder(
          siteHost: config.url,
          tagCache: ref.watch(tagCacheRepositoryProvider.future),
          sorter: TagSorter.defaults(),
          fetcher: (post, options) {
            if (post case final SzurubooruPost szurubooruPost) {
              return szurubooruPost.tagDetails;
            } else {
              return TagExtractor.extractTagsFromGenericPost(post);
            }
          },
        );
      },
    );

final szurubooruMetatagExtractorProvider = Provider<MetatagExtractor>(
  (ref) =>
      DefaultMetatagExtractor(metatags: Set.unmodifiable(szurubooruMetatags)),
);

final szurubooruQueryMatcherProvider = Provider<TextMatcher>(
  (ref) => MetatagQueryMatcher(
    MetatagHighlighter.colon(szurubooruMetatags),
  ),
);
