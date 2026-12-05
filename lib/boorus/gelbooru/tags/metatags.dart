// Project imports:
import '../../../core/tags/metatag/types.dart';

// Mirrors gelbooru's howto:cheatsheet wiki page.
const gelbooruMetatags = <Metatag>[
  // Filters
  Metatag(
    name: 'rating',
    description: 'Content rating',
    example: 'rating:general',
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
    example: 'height:>1000',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'id',
    description: 'Post ID',
    example: 'id:>1000',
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

  // Collections
  Metatag(
    name: 'fav',
    description: 'Favorited by user ID',
    example: 'fav:1',
    group: MetatagGroup.collection,
  ),
  Metatag(
    name: 'pool',
    description: 'In pool ID',
    example: 'pool:2',
    group: MetatagGroup.collection,
  ),

  // Results
  Metatag(
    name: 'sort',
    description: 'Sort results',
    example: 'sort:score:desc',
    group: MetatagGroup.result,
  ),
];

const gelbooruDefaultMetatags = [
  'sort',
  'score',
  'rating',
];
