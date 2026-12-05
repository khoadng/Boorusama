// Project imports:
import '../../../core/tags/metatag/types.dart';

// Mirrors e621's help/cheatsheet and e621ng's app/logical/tag_query.rb.
const e621Metatags = <Metatag>[
  // Filters
  Metatag(
    name: 'rating',
    description: 'Content rating',
    example: 'rating:safe',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'type',
    aliases: ['filetype'],
    description: 'File type',
    example: 'type:webm',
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
    description: 'Image megapixels',
    example: 'mpixels:>=4',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'ratio',
    description: 'Aspect ratio',
    example: 'ratio:16:9',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'filesize',
    description: 'File size',
    example: 'filesize:>2MB',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'duration',
    description: 'Video length in seconds',
    example: 'duration:>120',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'date',
    description: 'Upload date',
    example: 'date:week',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'age',
    description: 'Uploaded within',
    example: 'age:<1d',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'status',
    description: 'Post status',
    example: 'status:any',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'source',
    description: 'Source URL',
    example: 'source:*pixiv*',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'description',
    description: 'Description text',
    example: 'description:"hello there"',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'note',
    description: 'Note text',
    example: 'note:hello',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'md5',
    description: 'File MD5 hash',
    example: 'md5:d41d8cd98f00b204e9800998ecf8427e',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'id',
    description: 'Post ID',
    example: 'id:>1000',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'score',
    description: 'Score',
    example: 'score:>=100',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'favcount',
    description: 'Favorite count',
    example: 'favcount:>=50',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'parent',
    description: 'Child posts of a post',
    example: 'parent:1234',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'child',
    description: 'Has child posts',
    example: 'child:any',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'ischild',
    aliases: ['hasparent'],
    description: 'Is a child post',
    example: 'ischild:true',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'isparent',
    aliases: ['haschild', 'haschildren'],
    description: 'Is a parent post',
    example: 'isparent:true',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'hassource',
    description: 'Has a source',
    example: 'hassource:true',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'hasdescription',
    description: 'Has a description',
    example: 'hasdescription:true',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'inpool',
    description: 'Is in a pool',
    example: 'inpool:true',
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
    name: 'approver',
    description: 'Approved by',
    example: 'approver:name',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'commenter',
    aliases: ['comm'],
    description: 'Commented on by',
    example: 'commenter:name',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'noter',
    description: 'Noted by',
    example: 'noter:name',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'votedup',
    aliases: ['upvote', 'upvoted', 'voteup'],
    description: 'Upvoted by you',
    example: 'votedup:me',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'voteddown',
    aliases: ['downvote', 'downvoted', 'votedown'],
    description: 'Downvoted by you',
    example: 'voteddown:me',
    group: MetatagGroup.people,
  ),
  // Collections
  Metatag(
    name: 'fav',
    aliases: ['favoritedby'],
    description: 'Favorited by',
    example: 'fav:name',
    group: MetatagGroup.collection,
  ),
  Metatag(
    name: 'pool',
    description: 'In a pool',
    example: 'pool:4',
    group: MetatagGroup.collection,
  ),
  Metatag(
    name: 'set',
    description: 'In a set',
    example: 'set:cute_rabbits',
    group: MetatagGroup.collection,
  ),
  // Counts
  Metatag(
    name: 'comment_count',
    description: 'Comment count',
    example: 'comment_count:>10',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'tagcount',
    description: 'Tag count',
    example: 'tagcount:>=50',
    group: MetatagGroup.count,
  ),
  // Results
  Metatag(
    name: 'order',
    description: 'Sort order, -order reverses',
    example: 'order:score',
    group: MetatagGroup.result,
  ),
  Metatag(
    name: 'limit',
    description: 'Posts per page',
    example: 'limit:100',
    isFree: true,
    group: MetatagGroup.result,
  ),
  Metatag(
    name: 'randseed',
    description: 'Seed for random order',
    example: 'randseed:42',
    group: MetatagGroup.result,
  ),
];

const e621DefaultMetatags = [
  'order',
  'score',
  'rating',
  'fav',
];
