// Project imports:
import '../../../core/tags/metatag/types.dart';

// Mirrors moebooru's /help/cheatsheet page and Tag parse_methods.rb.
// Metatags never count toward the tag limit there, so none are marked free.
const moebooruMetatags = <Metatag>[
  // Filters
  Metatag(
    name: 'rating',
    description: 'Content rating',
    example: 'rating:safe',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'score',
    description: 'Post score',
    example: 'score:>=100',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'width',
    description: 'Image width',
    example: 'width:>=1920',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'height',
    description: 'Image height',
    example: 'height:>=1080',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'mpixels',
    description: 'Image size in megapixels',
    example: 'mpixels:2.5..',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'ratio',
    description: 'Aspect ratio',
    example: 'ratio:16:9',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'id',
    description: 'Post ID',
    example: 'id:>1000',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'date',
    description: 'Upload date',
    example: 'date:2020-01-01..',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'ext',
    description: 'File extension',
    example: 'ext:png',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'source',
    description: 'Source URL prefix',
    example: 'source:https://twitter.com',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'md5',
    description: 'File MD5 hash',
    example: 'md5:d41d8cd98f00b204e9800998ecf8427e',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'parent',
    description: 'Child posts of a post',
    example: 'parent:none',
    group: MetatagGroup.filter,
  ),

  // People
  Metatag(
    name: 'user',
    description: 'Uploaded by',
    example: 'user:name',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'vote',
    description: 'Voted by user with score',
    example: 'vote:3:name',
    group: MetatagGroup.people,
  ),

  // Collections
  Metatag(
    name: 'fav',
    description: 'Favorited by user',
    example: 'fav:name',
    group: MetatagGroup.collection,
  ),
  Metatag(
    name: 'pool',
    description: 'In pool ID',
    example: 'pool:1234',
    group: MetatagGroup.collection,
  ),

  // Results
  Metatag(
    name: 'order',
    description: 'Sort results',
    example: 'order:score',
    group: MetatagGroup.result,
  ),
  Metatag(
    name: 'limit',
    description: 'Posts per page',
    example: 'limit:100',
    group: MetatagGroup.result,
  ),
];

const moebooruDefaultMetatags = [
  'order',
  'score',
  'rating',
];
