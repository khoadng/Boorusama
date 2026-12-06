// Package imports:
import 'package:booru_clients/generated.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';

final moebooruMetatagCatalog = MetatagCatalog.fromConfig(
  BooruYamlConfigs.moebooru,
);

final moebooruMetatags = moebooruMetatagCatalog.metatags;
final moebooruDefaultMetatags = moebooruMetatagCatalog.defaults;
