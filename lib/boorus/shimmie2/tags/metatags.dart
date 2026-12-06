// Package imports:
import 'package:booru_clients/generated.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';

final shimmie2MetatagCatalog = MetatagCatalog.fromConfig(
  BooruYamlConfigs.shimmie2,
);

final shimmie2Metatags = shimmie2MetatagCatalog.metatags;
final shimmie2DefaultMetatags = shimmie2MetatagCatalog.defaults;
