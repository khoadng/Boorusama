// Project imports:
import '../../../core/tags/metatag/types.dart';

const szurubooruMetatags = <Metatag>[
  // Filters
  Metatag(
    name: 'id',
    description: 'Post ID',
    example: 'id:1000..',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'score',
    description: 'Post score',
    example: 'score:10..',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'safety',
    aliases: ['rating'],
    description: 'Rating: safe, sketchy, unsafe',
    example: 'safety:safe',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'type',
    description: 'Image, animation, video, flash',
    example: 'type:video',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'md5',
    description: 'File MD5 hash',
    example: 'md5:d34e4cf0a437a5d65f8e82b7bcd02606',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'file-size',
    description: 'File size in bytes',
    example: 'file-size:1000000..',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'image-width',
    aliases: ['width'],
    description: 'Image width',
    example: 'image-width:1920..',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'image-height',
    aliases: ['height'],
    description: 'Image height',
    example: 'image-height:1080..',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'image-aspect-ratio',
    aliases: ['image-ar', 'aspect-ratio', 'ar'],
    description: 'Width divided by height',
    example: 'image-aspect-ratio:1.5..',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'creation-date',
    aliases: ['creation-time', 'date', 'time'],
    description: 'Upload date',
    example: 'creation-date:2024-01-01..',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'flag',
    description: 'Post flag: loop, sound',
    example: 'flag:sound',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'special',
    description: 'fav, liked, disliked, tumbleweed',
    example: 'special:tumbleweed',
    group: MetatagGroup.filter,
  ),

  // People
  Metatag(
    name: 'uploader',
    aliases: ['upload', 'submit'],
    description: 'Uploaded by',
    example: 'uploader:name',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'comment',
    description: 'Commented on by',
    example: 'comment:name',
    group: MetatagGroup.people,
  ),

  // Collections
  Metatag(
    name: 'fav',
    description: 'Favorited by',
    example: 'fav:name',
    group: MetatagGroup.collection,
  ),
  Metatag(
    name: 'pool',
    description: 'Posts in a pool',
    example: 'pool:12',
    group: MetatagGroup.collection,
  ),

  // Counts
  Metatag(
    name: 'tag-count',
    description: 'Number of tags',
    example: 'tag-count:20..',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'comment-count',
    description: 'Number of comments',
    example: 'comment-count:1..',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'fav-count',
    description: 'Number of favorites',
    example: 'fav-count:10..',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'note-count',
    description: 'Number of notes',
    example: 'note-count:1..',
    group: MetatagGroup.count,
  ),

  // Results
  Metatag(
    name: 'sort',
    description: 'Sort results, -sort reverses',
    example: 'sort:score',
    group: MetatagGroup.result,
  ),
];

const szurubooruDefaultMetatags = [
  'sort',
  'score',
];
