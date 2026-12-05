// Project imports:
import '../../../core/tags/metatag/types.dart';

const kSankakuMetatags = <Metatag>[
  // Filters
  Metatag(
    name: 'rating',
    description: 'Content rating: s, q, e',
    example: 'rating:s',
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
    description: 'Post score',
    example: 'score:>=10',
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
    example: 'mpixels:>=2',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'filesize',
    description: 'File size',
    example: 'filesize:>1MB',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'duration',
    description: 'Video length in seconds',
    example: 'duration:>=30',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'date',
    description: 'Upload date',
    example: 'date:2024-01-01',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'md5',
    description: 'File MD5 hash',
    example: 'md5:d34e4cf0a437a5d65f8e82b7bcd02606',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'file_type',
    description: 'File type',
    example: 'file_type:video',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'parent',
    description: 'Child posts of a post',
    example: 'parent:1234',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'has_children',
    description: 'Posts with child posts',
    example: 'has_children:true',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'status',
    description: 'Post status',
    example: 'status:pending',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'locked',
    description: 'Posts with a locked field',
    example: 'locked:rating',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'unlocked',
    description: 'Posts with an unlocked field',
    example: 'unlocked:rating',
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
    name: 'user_level',
    description: 'Uploader level',
    example: 'user_level:member',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'approver',
    description: 'Approved by',
    example: 'approver:name',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'deleter',
    description: 'Deleted by',
    example: 'deleter:name',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'flagger',
    description: 'Flagged by',
    example: 'flagger:name',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'voted',
    description: 'Voted on by',
    example: 'voted:name',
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
    example: 'pool:1234',
    group: MetatagGroup.collection,
  ),
  Metatag(
    name: 'in_visible_pool',
    description: 'Posts in a visible pool',
    example: 'in_visible_pool:true',
    group: MetatagGroup.collection,
  ),
  Metatag(
    name: 'collection',
    description: 'Posts in a collection',
    example: 'collection:1234',
    group: MetatagGroup.collection,
  ),
  Metatag(
    name: 'sub',
    description: 'Tag subscriptions of a user',
    example: 'sub:name',
    group: MetatagGroup.collection,
  ),

  // Counts
  Metatag(
    name: 'note_count',
    description: 'Number of notes',
    example: 'note_count:>=1',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'total_tag_count',
    description: 'Total number of tags',
    example: 'total_tag_count:>=20',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'general_tag_count',
    description: 'Number of general tags',
    example: 'general_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'artist_tag_count',
    description: 'Number of artist tags',
    example: 'artist_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'character_tag_count',
    description: 'Number of character tags',
    example: 'character_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'copyright_tag_count',
    description: 'Number of copyright tags',
    example: 'copyright_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'anatomy_tag_count',
    description: 'Number of anatomy tags',
    example: 'anatomy_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'pose_tag_count',
    description: 'Number of pose tags',
    example: 'pose_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'activity_tag_count',
    description: 'Number of activity tags',
    example: 'activity_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'role_tag_count',
    description: 'Number of role tags',
    example: 'role_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'flora_tag_count',
    description: 'Number of flora tags',
    example: 'flora_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'fauna_tag_count',
    description: 'Number of fauna tags',
    example: 'fauna_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'entity_tag_count',
    description: 'Number of entity tags',
    example: 'entity_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'object_tag_count',
    description: 'Number of object tags',
    example: 'object_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'substance_tag_count',
    description: 'Number of substance tags',
    example: 'substance_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'setting_tag_count',
    description: 'Number of setting tags',
    example: 'setting_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'language_tag_count',
    description: 'Number of language tags',
    example: 'language_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'medium_tag_count',
    description: 'Number of medium tags',
    example: 'medium_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'meta_tag_count',
    description: 'Number of meta tags',
    example: 'meta_tag_count:>=2',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'automatic_tag_count',
    description: 'Number of automatic tags',
    example: 'automatic_tag_count:>=2',
    group: MetatagGroup.count,
  ),

  // Results
  Metatag(
    name: 'order',
    description: 'Sort results',
    example: 'order:popularity',
    group: MetatagGroup.result,
  ),
  Metatag(
    name: 'recommended_for',
    description: 'Recommended for a user',
    example: 'recommended_for:name',
    group: MetatagGroup.result,
  ),
  Metatag(
    name: 'recommended_for_post',
    description: 'Similar to a post',
    example: 'recommended_for_post:1234',
    group: MetatagGroup.result,
  ),
];

const kSankakuDefaultMetatags = [
  'order',
  'rating',
];
