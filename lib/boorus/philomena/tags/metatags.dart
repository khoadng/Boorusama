// Package imports:
import 'package:booru_clients/generated.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';

final philomenaMetatagCatalog = MetatagCatalog.fromConfig(
  BooruYamlConfigs.philomena,
  comparison: philomenaComparison,
);

final philomenaMetatags = philomenaMetatagCatalog.metatags;
final philomenaDefaultMetatags = philomenaMetatagCatalog.defaults;

const philomenaComparison = MetatagComparison({
  MetatagComparator.greater: '.gt',
  MetatagComparator.atLeast: '.gte',
  MetatagComparator.less: '.lt',
  MetatagComparator.atMost: '.lte',
});
