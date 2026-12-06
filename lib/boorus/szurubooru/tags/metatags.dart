// Package imports:
import 'package:booru_clients/generated.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';

final szurubooruMetatagCatalog = MetatagCatalog.fromConfig(
  BooruYamlConfigs.szurubooru,
);

final szurubooruMetatags = szurubooruMetatagCatalog.metatags;
final szurubooruDefaultMetatags = szurubooruMetatagCatalog.defaults;
