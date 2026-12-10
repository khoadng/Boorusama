// Package imports:
import 'package:collection/collection.dart';

// Project imports:
import '../../../core/search/queries/types.dart';
import '../../../core/tags/metatag/types.dart';

class PhilomenaQueryLanguage implements QueryLanguage {
  const PhilomenaQueryLanguage({this.metatags});

  final MetatagExtractor? metatags;

  static const _operators = {
    '-': FilterOperator.not,
    '!': FilterOperator.not,
  };

  @override
  bool get multilineEdit => false;

  @override
  List<String> parseQuery(String text) {
    final tags = <String>[];
    final buffer = StringBuffer();
    var depth = 0;

    void flush() {
      if (buffer.toString().trim() case final tag when tag.isNotEmpty) {
        tags.add(tag);
      }
      buffer.clear();
    }

    for (final char in text.split('')) {
      switch (char) {
        case '(':
          depth++;
          buffer.write(char);
        case ')':
          if (depth > 0) depth--;
          buffer.write(char);
        case ',' when depth == 0:
          flush();
        default:
          buffer.write(char);
      }
    }
    flush();

    return tags;
  }

  @override
  List<String> parseInput(String input) => parseQuery(input);

  @override
  ParsedTag parseTag(String tag) => tag.contains('(')
      ? ParsedTag(raw: tag, display: tag, bare: tag, isExpression: true)
      : parseTagParts(
          tag,
          operators: _operators,
          metatags: metatags,
          replaceUnderscores: false,
        );

  @override
  String formatQuery(List<String> tags) => tags.join(', ');

  @override
  String formatForEdit(List<String> tags) => tags.join(', ');

  @override
  bool sameSearch(List<String> a, List<String> b) =>
      const ListEquality<String>().equals(a, b);

  @override
  CompletionTarget completion(String text, {bool multiToken = false}) =>
      completionAfterComma(
        text,
        multiToken: multiToken,
        operators: _operators,
        ignoreInsideParens: true,
      );
}
