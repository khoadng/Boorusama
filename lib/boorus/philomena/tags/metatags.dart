// Project imports:
import '../../../core/tags/metatag/types.dart';

// Numeric and date fields take .gt/.gte/.lt/.lte suffixes (score.gte:100).
const philomenaMetatags = <Metatag>[
  // Filters
  Metatag(
    name: 'score',
    description: 'Net score',
    example: 'score.gte:100',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'wilson_score',
    description: 'Lower bound of vote confidence',
    example: 'wilson_score.gte:0.9',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'id',
    description: 'Image ID',
    example: 'id.lt:1000',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'width',
    description: 'Image width',
    example: 'width.gte:1920',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'height',
    description: 'Image height',
    example: 'height.gte:1080',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'aspect_ratio',
    description: 'Width divided by height',
    example: 'aspect_ratio:1',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'pixels',
    description: 'Total pixel count',
    example: 'pixels.gte:2000000',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'size',
    description: 'File size in bytes',
    example: 'size.lt:1000000',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'duration',
    description: 'Video length in seconds',
    example: 'duration.gte:30',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'created_at',
    description: 'Upload date',
    example: 'created_at.gte:2024-01-01',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'mime_type',
    description: 'File MIME type',
    example: 'mime_type:image/png',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'original_format',
    description: 'Original file extension',
    example: 'original_format:gif',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'animated',
    description: 'Animated images only',
    example: 'animated:true',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'source_url',
    description: 'Source URL',
    example: 'source_url:*pixiv*',
    group: MetatagGroup.filter,
  ),
  Metatag(
    name: 'description',
    description: 'Text in the description',
    example: 'description:commission',
    group: MetatagGroup.filter,
  ),
  // People
  Metatag(
    name: 'uploader',
    description: 'Uploaded by user',
    example: 'uploader:username',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'faved_by',
    description: 'Favorited by user',
    example: 'faved_by:username',
    group: MetatagGroup.people,
  ),
  Metatag(
    name: 'my',
    description: 'Your own lists, login required',
    example: 'my:faves',
    group: MetatagGroup.people,
  ),
  // Collections
  Metatag(
    name: 'gallery_id',
    description: 'Images in a gallery',
    example: 'gallery_id:1234',
    group: MetatagGroup.collection,
  ),
  // Counts
  Metatag(
    name: 'upvotes',
    description: 'Upvote count',
    example: 'upvotes.gte:100',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'downvotes',
    description: 'Downvote count',
    example: 'downvotes.lt:10',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'faves',
    description: 'Favorite count',
    example: 'faves.gte:50',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'comment_count',
    description: 'Comment count',
    example: 'comment_count.gte:5',
    group: MetatagGroup.count,
  ),
  Metatag(
    name: 'tag_count',
    description: 'Tag count',
    example: 'tag_count.gte:20',
    group: MetatagGroup.count,
  ),
];

const philomenaDefaultMetatags = [
  'score',
  'faves',
  'my',
];
