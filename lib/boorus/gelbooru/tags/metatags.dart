// Package imports:
import 'package:booru_clients/generated.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';

final gelbooruMetatagCatalog = MetatagCatalog.fromConfig(
  BooruYamlConfigs.gelbooru,
);

final gelbooruMetatags = gelbooruMetatagCatalog.metatags;
final gelbooruDefaultMetatags = gelbooruMetatagCatalog.defaults;
