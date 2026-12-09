// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../../../../router.dart';
import '../../../options/types.dart';
import '../../../selected_tags/types.dart';
import 'tag_category_param.dart';

class SearchParams extends Equatable {
  const SearchParams({
    this.query,
    this.tags,
    this.page,
    this.scrollPosition,
    this.fromSearchBar,
    this.tagCategories,
    this.order,
    this.options = SearchOptionValues.empty,
  });

  factory SearchParams.fromUri(Uri uri) {
    final params = uri.queryParameters;
    final tagCategories = TagCategoryParam.tryParse(params['tag_categories']);

    return SearchParams(
      query: params[kInitialQueryKey],
      tags: switch (params['tags']) {
        final tags? => _buildTagSetWithCategories(tags, tagCategories),
        _ => null,
      },
      page: int.tryParse(params['page'] ?? ''),
      scrollPosition: int.tryParse(params['position'] ?? ''),
      fromSearchBar: switch (params['from_search_bar']) {
        'true' => true,
        'false' => false,
        _ => null,
      },
      tagCategories: tagCategories,
      order: params['order'],
      options: SearchOptionValues.decode(params['options']),
    );
  }

  final String? query;
  final SearchTagSet? tags;
  final int? page;
  final int? scrollPosition;
  final bool? fromSearchBar;
  final TagCategoryParam? tagCategories;
  final String? order;
  final SearchOptionValues options;

  Map<String, String> toQueryParams() {
    final categories = TagCategoryParam.fromTagSet(tags);

    return {
      kInitialQueryKey: ?query,
      'tags': ?tags?.toString(),
      'page': ?page?.toString(),
      'position': ?scrollPosition?.toString(),
      'from_search_bar': ?fromSearchBar?.toString(),
      'tag_categories': ?categories.toJson(),
      'order': ?order,
      'options': ?switch (options.encode()) {
        '' => null,
        final encoded => encoded,
      },
    };
  }

  @override
  List<Object?> get props => [
    query,
    tags,
    page,
    scrollPosition,
    fromSearchBar,
    tagCategories,
    order,
    options,
  ];

  static SearchTagSet? _buildTagSetWithCategories(
    String tags,
    TagCategoryParam? categories,
  ) {
    final tagSet = SearchTagSet();
    final tagList = queryAsList(tags);

    for (final tagString in tagList) {
      final category = categories?[tagString];

      tagSet.addTag(
        TagSearchItem.fromString(
          tagString,
          category: category,
        ),
      );
    }

    return tagSet;
  }
}
