// Project imports:
import '../../../core/tags/metatag/types.dart';

// Mirrors the "Searching Query Syntax" section of Hybooru's README.
const hybooruMetatags = <Metatag>[
  // Filters
  Metatag(
    name: 'rating',
    description: 'Numeric rating or range',
    example: 'rating:2-4',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'system',
    description: 'inbox, archive or trash',
    example: 'system:inbox',
    group: MetatagGroup.filter,
  ),
  // Results
  Metatag(
    name: 'order',
    description: 'Sort by date, id, score, size',
    example: 'order:date_desc',
    group: MetatagGroup.result,
  ),
];

const hybooruDefaultMetatags = [
  'order',
];
