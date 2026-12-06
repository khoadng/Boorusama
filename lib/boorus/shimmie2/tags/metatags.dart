// Package imports:
import 'package:booru_clients/generated.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';

final shimmie2MetatagCatalog = MetatagCatalog.fromConfig(
  BooruYamlConfigs.shimmie2,
  comparison: shimmie2Comparison,
);

final shimmie2Metatags = shimmie2MetatagCatalog.metatags;
final shimmie2DefaultMetatags = shimmie2MetatagCatalog.defaults;

const shimmie2Comparison = MetatagComparison({
  MetatagComparator.greater: '>',
  MetatagComparator.atLeast: '>=',
  MetatagComparator.less: '<',
  MetatagComparator.atMost: '<=',
});
