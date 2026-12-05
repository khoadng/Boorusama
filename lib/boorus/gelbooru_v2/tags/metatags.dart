// Project imports:
import '../../../core/tags/metatag/types.dart';

// Mirrors the stock index.php?page=help&topic=cheatsheet page.
const gelbooruV2Metatags = <Metatag>[
  // Filters
  Metatag(
    name: 'rating',
    description: 'Content rating',
    example: 'rating:questionable',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'score',
    description: 'Score, updated daily',
    example: 'score:>=10',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'width',
    description: 'Image width',
    example: 'width:>=1000',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'height',
    description: 'Image height',
    example: 'height:>=1000',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'parent',
    description: 'Child posts of a post',
    example: 'parent:1234',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'md5',
    description: 'File MD5 hash, * for prefix',
    example: 'md5:abc*',
    group: MetatagGroup.filter,
  ),

  // People
  Metatag(
    name: 'user',
    description: 'Uploaded by',
    example: 'user:name',
    group: MetatagGroup.people,
  ),

  // Results
  Metatag(
    name: 'sort',
    description: 'Sort results',
    example: 'sort:updated:desc',
    group: MetatagGroup.result,
  ),
];

const gelbooruV2DefaultMetatags = [
  'sort',
  'score',
];
