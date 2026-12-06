// Package imports:
import 'package:foundation/foundation.dart';

// Project imports:
import '../../../../search/queries/types.dart';
import 'metatag.dart';
import 'metatag_highlighter.dart';

class PatternMetatagExtractor implements MetatagExtractor {
  const PatternMetatagExtractor(this.highlighter);

  final MetatagHighlighter highlighter;

  static final _trailingSeparator = RegExp(r'[:=<>]+$');

  @override
  String? fromString(String value) {
    final operator = FilterOperator.fromString(value.getFirstCharacter());
    final query = stripFilterOperator(value, operator);

    return switch (highlighter.head.matchAsPrefix(query)?.group(0)) {
      final head? => switch (head.replaceFirst(_trailingSeparator, '')) {
        final name when name.isNotEmpty => name,
        _ => null,
      },
      null => null,
    };
  }

  @override
  bool hasMetatag(String query) => fromString(query) != null;
}
