// Package imports:
import 'package:equatable/equatable.dart';
import 'package:foundation/foundation.dart';

// Project imports:
import '../../tags/metatag/types.dart';
import '../queries/types.dart';

class TagSearchItem extends Equatable {
  const TagSearchItem._({
    required this.tag,
    required this.operator,
    required this.originalTag,
    required this.isRaw,
    this.metatag,
    this.metatagSeparator = ':',
    this.category,
  });

  const TagSearchItem.raw({
    required this.tag,
  }) : operator = FilterOperator.none,
       isRaw = true,
       originalTag = tag,
       category = null,
       metatag = null,
       metatagSeparator = ':';

  factory TagSearchItem.fromString(
    String query, {
    MetatagExtractor? extractor,
    String? category,
  }) {
    final operator = FilterOperator.fromString(query.getFirstCharacter());
    final tag = stripFilterOperator(query, operator);
    final metatag = switch (extractor?.fromString(query)) {
      final name? when tag.startsWith(name) => name,
      _ => null,
    };

    if (metatag == null) {
      return TagSearchItem._(
        tag: tag.replaceAll('_', ' '),
        operator: operator,
        originalTag: query,
        isRaw: false,
        category: category,
      );
    }

    final rest = tag.substring(metatag.length);
    final (separator, value) = switch (rest) {
      _ when rest.startsWith(':') || rest.startsWith('=') => (
        rest[0],
        rest.substring(1),
      ),
      _ => ('', rest),
    };

    return TagSearchItem._(
      tag: value.replaceAll('_', ' '),
      operator: operator,
      metatag: metatag,
      metatagSeparator: separator,
      originalTag: query,
      isRaw: false,
      category: category,
    );
  }

  final String originalTag;
  final String tag;
  final FilterOperator operator;
  final String? metatag;

  final String metatagSeparator;
  final bool isRaw;
  final String? category;

  TagSearchItem withQuery(
    String query, {
    MetatagExtractor? extractor,
  }) => isRaw
      ? TagSearchItem.raw(tag: query)
      : TagSearchItem.fromString(
          query,
          extractor: extractor,
          category: category,
        );

  // This assume no whitespace in the tag, which is true for most boorus
  String get rawTag => tag.replaceAll(' ', '_');

  @override
  List<Object?> get props => [
    tag,
    operator,
    metatag,
    metatagSeparator,
    isRaw,
    originalTag,
    category,
  ];

  @override
  String toString() => isRaw
      ? tag
      : '$operator${metatag ?? ''}${metatag != null ? metatagSeparator : ''}$tag'
            .replaceAll(
              ' ',
              '_',
            );
}
