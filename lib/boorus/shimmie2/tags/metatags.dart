// Project imports:
import '../../../core/tags/metatag/types.dart';

// Terms accept ':' or '='; numeric terms also take <, <=, >, >= (filesize>=1mb).
// Availability depends on the extensions a site enables.
const shimmie2Metatags = <Metatag>[
  // Filters
  Metatag(
    name: 'rating',
    description: 'Content rating',
    example: 'rating:s',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'score',
    description: 'Vote score',
    example: 'score>=5',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'id',
    description: 'Post ID',
    example: 'id>1000',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'md5',
    aliases: ['hash'],
    description: 'File MD5 hash',
    example: 'md5:d41d8cd98f00b204e9800998ecf8427e',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'filename',
    aliases: ['name'],
    description: 'Original file name',
    example: 'filename:image.png',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'filesize',
    description: 'File size',
    example: 'filesize>=1mb',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'posted',
    description: 'Upload date',
    example: 'posted>=2024-01-01',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'width',
    description: 'Image width',
    example: 'width>=1920',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'height',
    description: 'Image height',
    example: 'height>=1080',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'ratio',
    description: 'Aspect ratio',
    example: 'ratio=16:9',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'length',
    description: 'Video length',
    example: 'length>=1m',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'ext',
    description: 'File extension',
    example: 'ext:webm',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'source',
    description: 'Source URL, or none',
    example: 'source:none',
    group: MetatagGroup.filter,
  ),
  // People
  Metatag(
    name: 'favorited_by',
    description: 'Favorited by user',
    example: 'favorited_by:username',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'commented_by',
    description: 'Commented on by user',
    example: 'commented_by:username',
    group: MetatagGroup.people,
  ),
  // Collections
  Metatag(
    name: 'parent',
    description: 'Children of a post',
    example: 'parent:1234',
    group: MetatagGroup.collection,
  ),
  Metatag(
    name: 'child',
    description: 'Posts with children',
    example: 'child:any',
    group: MetatagGroup.collection,
  ),
  // Counts
  Metatag(
    name: 'favorites',
    description: 'Favorite count',
    example: 'favorites>=10',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'comments',
    description: 'Comment count',
    example: 'comments>=5',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'tags',
    description: 'Tag count',
    example: 'tags>=20',
    group: MetatagGroup.count,
  ),
  // Result
  Metatag(
    name: 'order',
    description: 'Sort results',
    example: 'order:score_desc',
    group: MetatagGroup.result,
  ),
];

const shimmie2DefaultMetatags = [
  'order',
  'score',
];
