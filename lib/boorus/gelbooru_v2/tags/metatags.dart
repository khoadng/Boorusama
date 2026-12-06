// Package imports:
import 'package:booru_clients/generated.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';

final gelbooruV2MetatagCatalog = MetatagCatalog.fromConfig(
  BooruYamlConfigs.gelbooruV2,
);

final gelbooruV2Metatags = gelbooruV2MetatagCatalog.metatags;
final gelbooruV2DefaultMetatags = gelbooruV2MetatagCatalog.defaults;
