// Package imports:
import 'package:booru_clients/generated.dart';

// Project imports:
import '../../../../../core/tags/metatag/types.dart';

final danbooruMetatagCatalog = MetatagCatalog.fromConfig(
  BooruYamlConfigs.danbooru,
);

final danbooruMetatags = danbooruMetatagCatalog.metatags;
final danbooruDefaultMetatags = danbooruMetatagCatalog.defaults;
