// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../core/configs/config/types.dart';
import '../../../core/search/queries/types.dart';
import '../../../core/tags/autocompletes/types.dart';
import '../../../core/tags/local/providers.dart';
import '../../../core/tags/metatag/types.dart';
import '../../../core/tags/tag/types.dart';
import '../../../foundation/riverpod/riverpod.dart';
import '../../gelbooru/tags/metatag_extractor.dart';
import '../../gelbooru/tags/types.dart';
import '../client_provider.dart';
import 'metatags.dart';
import 'parser.dart';
import 'query_composer.dart';

final gelbooruV2TagsFromIdProvider = FutureProvider.autoDispose
    .family<List<Tag>, (BooruConfigAuth, int)>(
      (ref, params) async {
        ref.cacheFor(const Duration(minutes: 5));

        final (config, id) = params;
        final client = ref.watch(gelbooruV2ClientProvider(config));

        final data = await client.getTagsFromPostId(postId: id);

        return data.map(mapGelbooruV2TagDtoToTag).toList();
      },
    );

final gelbooruV2TagQueryComposerProvider =
    Provider.family<TagQueryComposer, BooruConfigSearch>(
      (ref, config) => GelbooruV2TagQueryComposer(config: config),
    );

final gelbooruV2TagExtractorProvider =
    Provider.family<TagExtractor, BooruConfigAuth>(
      (ref, config) {
        return TagExtractorBuilder(
          siteHost: config.url,
          tagCache: ref.watch(tagCacheRepositoryProvider.future),
          sorter: TagSorter.defaults(),
          fetcher: (post, options) async {
            final tags = await ref.read(
              gelbooruV2TagsFromIdProvider((config, post.id)).future,
            );

            return tags;
          },
        );
      },
    );

final gelbooruV2AutocompleteRepoProvider =
    Provider.family<AutocompleteRepository, BooruConfigAuth>((ref, config) {
      final client = ref.watch(gelbooruV2ClientProvider(config));

      return AutocompleteRepositoryBuilder(
        autocomplete: (query) async {
          final dtos = await client.autocomplete(term: query.text, limit: 20);

          return dtos
              .map(mapGelbooruV2AutocompleteDtoToData)
              .where((e) => e != AutocompleteData.empty)
              .toList();
        },
      );
    });

final gelbooruV2MetatagsProvider =
    Provider.family<Set<Metatag>, BooruConfigAuth>(
      (ref, config) => {...gelbooruV2Metatags},
    );

final gelbooruV2SortableTagTypesProvider =
    Provider.family<Set<SortableTagType>, BooruConfigAuth>(
      (ref, config) => {
        const SortableTagType(name: 'id'),
        const SortableTagType(name: 'score'),
        const SortableTagType(name: 'rating'),
        const SortableTagType(name: 'user'),
        const SortableTagType(name: 'height'),
        const SortableTagType(name: 'width'),
        const SortableTagType(name: 'parent'),
        const SortableTagType(name: 'source'),
        const SortableTagType(name: 'updated'),
      },
    );

final gelbooruV2MetatagExtractorProvider =
    Provider.family<GelbooruMetatagExtractor, BooruConfigAuth>(
      (ref, config) => GelbooruMetatagExtractor(
        metatags: ref.watch(gelbooruV2MetatagsProvider(config)),
        sortableTypes: ref.watch(gelbooruV2SortableTagTypesProvider(config)),
      ),
    );

final gelbooruV2MetatagRegexProvider = Provider.family<RegExp, BooruConfigAuth>(
  (ref, config) {
    final metatags = ref
        .watch(gelbooruV2MetatagsProvider(config))
        .map((e) => e.name)
        .toList();
    final sortableTypes = ref
        .watch(gelbooruV2SortableTagTypesProvider(config))
        .map((e) => e.name)
        .toList();

    final pattern = buildMetatagRegexPattern(
      metatags: metatags,
      sortableTypes: sortableTypes,
    );

    return RegExp(pattern, caseSensitive: false);
  },
);
