// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import '../../../core/configs/config/types.dart';
import '../../../core/tags/autocompletes/types.dart';
import '../clients/providers.dart';
import '../../../core/tags/metatag/types.dart';
import '../../../core/tags/metatag/widgets.dart';
import 'metatags.dart';

final shimmie2AutocompleteRepoProvider =
    Provider.family<AutocompleteRepository, BooruConfigAuth>(
      (ref, config) {
        final client = ref.watch(shimmie2ClientProvider(config));

        return AutocompleteRepositoryBuilder(
          autocomplete: (query) async {
            final tags = await client.getAutocomplete(query: query.text);

            return tags
                .map(
                  (e) => AutocompleteData(
                    label: e.value?.toLowerCase().replaceAll('_', ' ') ?? '???',
                    value: e.value?.toLowerCase() ?? '???',
                    postCount: e.count,
                  ),
                )
                .toList();
          },
        );
      },
    );

final _shimmie2MetatagHighlighter = MetatagHighlighter.withSeparators(
  shimmie2Metatags,
  separators: [':', '=', ...shimmie2Comparison.tokens.values],
);

final shimmie2QueryMatcherProvider = Provider<TextMatcher>(
  (ref) => MetatagQueryMatcher(_shimmie2MetatagHighlighter),
);

final shimmie2MetatagExtractorProvider = Provider<MetatagExtractor>(
  (ref) => PatternMetatagExtractor(_shimmie2MetatagHighlighter),
);
