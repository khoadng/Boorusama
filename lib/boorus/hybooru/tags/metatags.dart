// Package imports:
import 'package:booru_clients/generated.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';

final hybooruMetatagCatalog = MetatagCatalog.fromConfig(
  BooruYamlConfigs.hybooru,
);

final hybooruMetatags = hybooruMetatagCatalog.metatags;
final hybooruDefaultMetatags = hybooruMetatagCatalog.defaults;
