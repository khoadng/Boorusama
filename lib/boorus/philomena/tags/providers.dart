// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import '../../../core/configs/config/types.dart';
import '../../../core/tags/autocompletes/types.dart';
import '../client_provider.dart';
import 'parser.dart';
import '../../../core/tags/metatag/types.dart';
import '../../../core/tags/metatag/widgets.dart';
import 'metatags.dart';

final philomenaAutoCompleteRepoProvider =
    Provider.family<AutocompleteRepository, BooruConfigAuth>((ref, config) {
      final client = ref.watch(philomenaClientProvider(config));

      return AutocompleteRepositoryBuilder(
        autocomplete: (query) => switch (query.text.length) {
          0 || 1 => Future.value([]),
          _ =>
            client
                .getTags(query: '${query.text}*')
                .then(
                  (value) => value
                      .map(
                        parsePhilomenaTagToAutocompleteData,
                      )
                      .toList(),
                ),
        },
      );
    });

final _philomenaMetatagHighlighter = MetatagHighlighter.withSuffixes(
  philomenaMetatags,
  suffixes: philomenaComparison.tokens.values.toList(),
);

final philomenaQueryMatcherProvider = Provider<TextMatcher>(
  (ref) => MetatagQueryMatcher(_philomenaMetatagHighlighter),
);

final philomenaMetatagExtractorProvider = Provider<MetatagExtractor>(
  (ref) => PatternMetatagExtractor(_philomenaMetatagHighlighter),
);
