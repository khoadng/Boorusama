// Package imports:
import 'package:booru_clients/generated.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';

final e621MetatagCatalog = MetatagCatalog.fromConfig(
  BooruYamlConfigs.e621,
);

final e621Metatags = e621MetatagCatalog.metatags;
final e621DefaultMetatags = e621MetatagCatalog.defaults;
