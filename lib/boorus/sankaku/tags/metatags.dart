// Package imports:
import 'package:booru_clients/generated.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';

final kSankakuMetatagCatalog = MetatagCatalog.fromConfig(
  BooruYamlConfigs.sankaku,
);

final kSankakuMetatags = kSankakuMetatagCatalog.metatags;
final kSankakuDefaultMetatags = kSankakuMetatagCatalog.defaults;
