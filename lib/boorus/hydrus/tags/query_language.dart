// Package imports:
import 'package:collection/collection.dart';

// Project imports:
import '../../../core/search/queries/types.dart';

class HydrusQueryLanguage implements QueryLanguage {
  const HydrusQueryLanguage();

  static const _operators = {'-': FilterOperator.not};

  @override
  bool get multilineEdit => true;

  @override
  List<String> parseInput(String input) {
    final trimmed = input.trim();
    return trimmed.isEmpty ? const [] : [trimmed];
  }

  @override
  ParsedTag parseTag(String tag) {
    final isNot = tag.startsWith('-');
    final operator = isNot ? FilterOperator.not : FilterOperator.none;
    final operatorSymbol = isNot ? '-' : '';
    final afterOp = isNot ? tag.substring(1) : tag;
    final colon = afterOp.indexOf(':');

    if (colon > 0 && colon < afterOp.length - 1) {
      return ParsedTag(
        raw: tag,
        display: afterOp.substring(colon + 1),
        bare: afterOp,
        operator: operator,
        operatorSymbol: operatorSymbol,
        metatag: afterOp.substring(0, colon),
        metatagSeparator: ':',
      );
    }

    return ParsedTag(
      raw: tag,
      display: afterOp,
      bare: afterOp,
      operator: operator,
      operatorSymbol: operatorSymbol,
    );
  }

  @override
  String formatQuery(List<String> tags) => tags.join(', ');

  @override
  String formatForEdit(List<String> tags) => tags.join('\n');

  @override
  List<String> parseQuery(String text) => [
    for (final line in text.split('\n'))
      if (line.trim() case final tag when tag.isNotEmpty) tag,
  ];

  @override
  bool sameSearch(List<String> a, List<String> b) =>
      const ListEquality<String>().equals(a, b);

  @override
  CompletionTarget completion(String text, {bool multiToken = false}) {
    if (multiToken && text.contains('\n')) {
      final lastNewline = text.lastIndexOf('\n');
      return completionForToken(
        text.substring(lastNewline + 1),
        before: text.substring(0, lastNewline + 1),
        operators: _operators,
      );
    }

    return completionForToken(text, operators: _operators);
  }
}
