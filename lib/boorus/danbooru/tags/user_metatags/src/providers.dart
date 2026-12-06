// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../../core/configs/config/types.dart';
import '../../../../../core/tags/metatag/providers.dart';
import '../../../../../core/tags/metatag/types.dart';
import 'danbooru_metatags.dart';

final _danbooruUserMetatagStore = UserMetatagStore(
  boxName: 'user_metatags',
  defaults: danbooruDefaultMetatags,
);

final danbooruUserMetatagsProvider = userMetatagsProvider(
  _danbooruUserMetatagStore,
);

final metatagsProvider = Provider<List<Metatag>>(
  (ref) => danbooruMetatags,
);

final danbooruMetatagExtractorProvider =
    Provider.family<DefaultMetatagExtractor, BooruConfigAuth>(
      (ref, config) => DefaultMetatagExtractor(
        metatags: ref.watch(metatagsProvider).toSet(),
      ),
    );
