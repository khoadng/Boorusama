// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../boorus/engine/providers.dart';
import '../../configs/config/providers.dart';
import '../../configs/config/types.dart';
import 'query_language.dart';
import 'tag_query_composer.dart';

final tagQueryComposerProvider =
    Provider.family<TagQueryComposer, BooruConfigSearch>(
      (ref, config) {
        final repo = ref
            .watch(booruEngineRegistryProvider)
            .getRepository(config.booruType);

        final composer = repo?.tagComposer(config);

        if (composer != null) {
          return composer;
        }

        return ref.watch(defaultTagQueryComposerProvider(config));
      },
    );

final defaultTagQueryComposerProvider =
    Provider.family<TagQueryComposer, BooruConfigSearch>(
      (ref, config) => DefaultTagQueryComposer(config: config),
    );

final queryLanguageProvider = Provider.family<QueryLanguage, BooruConfigAuth>(
  (ref, config) =>
      ref
          .watch(booruEngineRegistryProvider)
          .getRepository(config.booruType)
          ?.queryLanguage(config) ??
      const DefaultQueryLanguage(),
);

final queryLanguageByNameProvider = Provider.family<QueryLanguage, String>((
  ref,
  booruTypeName,
) {
  final active = ref.watchConfigAuth;
  if (booruTypeName.isEmpty || booruTypeName == active.booruType.name) {
    return ref.watch(queryLanguageProvider(active));
  }

  return ref
          .watch(booruEngineRegistryProvider)
          .getRepositoryByName(booruTypeName)
          ?.queryLanguage() ??
      const DefaultQueryLanguage();
});

final legacyTagQueryComposerProvider =
    Provider.family<TagQueryComposer, BooruConfigSearch>(
      (ref, config) => LegacyTagQueryComposer(config: config),
    );
