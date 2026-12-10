// Package imports:
import 'package:collection/collection.dart';

// Project imports:
import '../../../core/search/queries/types.dart';

class ZerochanQueryLanguage implements QueryLanguage {
  const ZerochanQueryLanguage();

  @override
  bool get multilineEdit => false;

  @override
  List<String> parseQuery(String text) => [
    for (final term in text.split(','))
      if (term.trim() case final tag when tag.isNotEmpty) tag,
  ];

  @override
  List<String> parseInput(String input) => parseQuery(input);

  @override
  ParsedTag parseTag(String tag) =>
      ParsedTag(raw: tag, display: tag, bare: tag);

  @override
  String formatQuery(List<String> tags) => tags.join(', ');

  @override
  String formatForEdit(List<String> tags) => tags.join(', ');

  @override
  bool sameSearch(List<String> a, List<String> b) =>
      const ListEquality<String>().equals(a, b);

  @override
  CompletionTarget completion(String text, {bool multiToken = false}) =>
      completionAfterComma(text, multiToken: multiToken);
}
