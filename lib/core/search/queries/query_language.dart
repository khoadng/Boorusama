// Package imports:
import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:foundation/foundation.dart';

// Project imports:
import '../../tags/metatag/types.dart';
import 'filter_operator.dart';

const kDefaultTagOperators = {
  '-': FilterOperator.not,
  '~': FilterOperator.or,
};

class ParsedTag extends Equatable {
  const ParsedTag({
    required this.raw,
    required this.display,
    required this.bare,
    this.operator = FilterOperator.none,
    this.operatorSymbol = '',
    this.metatag,
    this.metatagSeparator = '',
    this.isExpression = false,
  });

  final String raw;
  final String display;
  final String bare;
  final FilterOperator operator;
  final String operatorSymbol;
  final String? metatag;
  final String metatagSeparator;
  final bool isExpression;

  @override
  List<Object?> get props => [
    raw,
    display,
    bare,
    operator,
    operatorSymbol,
    metatag,
    metatagSeparator,
    isExpression,
  ];
}

typedef CompletionTarget = ({
  String before,
  String prefix,
  String term,
  String suffix,
});

abstract interface class QueryLanguage {
  List<String> parseInput(String input);
  ParsedTag parseTag(String tag);
  bool sameSearch(List<String> a, List<String> b);
  String formatQuery(List<String> tags);
  String formatForEdit(List<String> tags);
  List<String> parseQuery(String text);
  bool get multilineEdit;
  CompletionTarget completion(String text, {bool multiToken = false});
}

ParsedTag parseTagParts(
  String raw, {
  Map<String, FilterOperator> operators = kDefaultTagOperators,
  MetatagExtractor? metatags,
  bool replaceUnderscores = true,
}) {
  final first = raw.getFirstCharacter();
  final (operator, operatorSymbol, afterOp) = switch (operators[first]) {
    final op? => (op, first, raw.substring(1)),
    _ => (FilterOperator.none, '', raw),
  };

  String displayOf(String value) =>
      replaceUnderscores ? value.replaceAll('_', ' ') : value;

  if (metatags?.fromString(afterOp) case final name?
      when afterOp.startsWith(name)) {
    final rest = afterOp.substring(name.length);
    final (separator, value) = switch (rest) {
      _ when rest.startsWith(':') || rest.startsWith('=') => (
        rest[0],
        rest.substring(1),
      ),
      _ => ('', rest),
    };

    return ParsedTag(
      raw: raw,
      display: displayOf(value),
      bare: value,
      operator: operator,
      operatorSymbol: operatorSymbol,
      metatag: name,
      metatagSeparator: separator,
    );
  }

  return ParsedTag(
    raw: raw,
    display: displayOf(afterOp),
    bare: afterOp,
    operator: operator,
    operatorSymbol: operatorSymbol,
  );
}

CompletionTarget completionForToken(
  String text, {
  String before = '',
  String suffix = '',
  Map<String, FilterOperator> operators = kDefaultTagOperators,
  bool replaceSpacesWithUnderscores = false,
}) {
  final normalized = replaceSpacesWithUnderscores
      ? text.trim().replaceAll(' ', '_')
      : text.trim();
  final first = normalized.getFirstCharacter();
  final prefix = operators.containsKey(first) ? first : '';

  return (
    before: before,
    prefix: prefix,
    term: normalized.substring(prefix.length),
    suffix: suffix,
  );
}

CompletionTarget completionAfterComma(
  String text, {
  bool multiToken = false,
  Map<String, FilterOperator> operators = const {},
  bool ignoreInsideParens = false,
}) {
  final suffix = multiToken ? ', ' : '';
  final comma = _lastComma(text, ignoreInsideParens: ignoreInsideParens);

  if (comma == -1) {
    return completionForToken(text, suffix: suffix, operators: operators);
  }

  final prefixRaw = text.substring(0, comma).trimRight();
  final before = prefixRaw.isEmpty ? '' : '$prefixRaw, ';

  return completionForToken(
    text.substring(comma + 1),
    before: before,
    suffix: suffix,
    operators: operators,
  );
}

int _lastComma(String text, {required bool ignoreInsideParens}) {
  if (!ignoreInsideParens) return text.lastIndexOf(',');

  var depth = 0;
  var last = -1;
  for (var i = 0; i < text.length; i++) {
    switch (text[i]) {
      case '(':
        depth++;
      case ')':
        if (depth > 0) depth--;
      case ',' when depth == 0:
        last = i;
    }
  }
  return last;
}

class DefaultQueryLanguage implements QueryLanguage {
  const DefaultQueryLanguage({this.metatags});

  final MetatagExtractor? metatags;

  @override
  bool get multilineEdit => false;

  @override
  List<String> parseInput(String input) {
    final trimmed = input.trim();
    return trimmed.isEmpty ? const [] : [trimmed.replaceAll(' ', '_')];
  }

  @override
  ParsedTag parseTag(String tag) => tag.contains(' ')
      ? ParsedTag(raw: tag, display: tag, bare: tag, isExpression: true)
      : parseTagParts(tag, metatags: metatags);

  @override
  String formatQuery(List<String> tags) => tags.join(' ');

  @override
  String formatForEdit(List<String> tags) => tags.join(' ');

  @override
  List<String> parseQuery(String text) => [
    for (final tag in text.trim().split(RegExp(r'\s+')))
      if (tag.isNotEmpty) tag,
  ];

  @override
  bool sameSearch(List<String> a, List<String> b) =>
      const ListEquality<String>().equals(
        parseQuery(formatQuery(a)),
        parseQuery(formatQuery(b)),
      );

  @override
  CompletionTarget completion(String text, {bool multiToken = false}) {
    if (!multiToken) {
      return completionForToken(text, replaceSpacesWithUnderscores: true);
    }

    final lastSpace = text.lastIndexOf(' ');
    final before = lastSpace == -1 ? '' : text.substring(0, lastSpace + 1);
    final active = text.substring(lastSpace + 1);

    return completionForToken(active, before: before, suffix: ' ');
  }
}

class PlainTagQueryLanguage implements QueryLanguage {
  const PlainTagQueryLanguage({
    this.metatags,
    this.operators = const {},
  });

  final MetatagExtractor? metatags;
  final Map<String, FilterOperator> operators;

  @override
  bool get multilineEdit => true;

  @override
  List<String> parseInput(String input) {
    final trimmed = input.trim();
    return trimmed.isEmpty ? const [] : [trimmed];
  }

  @override
  ParsedTag parseTag(String tag) => parseTagParts(
    tag,
    operators: operators,
    metatags: metatags,
    replaceUnderscores: false,
  );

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
      final before = text.substring(0, lastNewline + 1);
      final active = text.substring(lastNewline + 1);

      return completionForToken(active, before: before, operators: operators);
    }

    return completionForToken(text, operators: operators);
  }
}
