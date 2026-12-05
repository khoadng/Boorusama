// Package imports:
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import 'metatag.dart';

class MetatagHighlighter {
  const MetatagHighlighter(this.head);

  /// `name:` style, e.g. `rating:s`.
  factory MetatagHighlighter.colon(Iterable<Metatag> metatags) =>
      MetatagHighlighter(
        RegExp('(?:${_alternation(metatags)}):', caseSensitive: false),
      );

  /// `name.suffix:` style, e.g. `score.gte:100`.
  factory MetatagHighlighter.withSuffixes(
    Iterable<Metatag> metatags, {
    required List<String> suffixes,
  }) => MetatagHighlighter(
    RegExp(
      '(?:${_alternation(metatags)})(?:${_escapeAll(suffixes)})?:',
      caseSensitive: false,
    ),
  );

  /// Operator as separator, e.g. `filesize>=1mb`.
  factory MetatagHighlighter.withSeparators(
    Iterable<Metatag> metatags, {
    required List<String> separators,
  }) => MetatagHighlighter(
    RegExp(
      '(?:${_alternation(metatags)})(?:${_escapeAll(separators)})',
      caseSensitive: false,
    ),
  );

  static const dataKey = 'metatag';

  static final _words = RegExp(r'\S+');
  static final _operators = RegExp('^[-~]+');

  /// Matched against the start of each word, after any `-`/`~` operator.
  final RegExp head;

  List<MatchResult> find(String text) => [
    for (final word in _words.allMatches(text)) ?_headOf(word),
  ];

  MatchResult? _headOf(RegExpMatch word) {
    final token = word.group(0) ?? '';
    final offset = _operators.firstMatch(token)?.end ?? 0;

    return switch (head.matchAsPrefix(token, offset)) {
      final match? when match.end > match.start => MatchResult(
        start: word.start + match.start,
        end: word.start + match.end,
        text: match.group(0) ?? '',
        priority: 0,
        data: const {dataKey: true},
      ),
      _ => null,
    };
  }

  static bool isMetatagMatch(Map<String, dynamic> data) =>
      data[dataKey] == true;

  // Longest first so a name never shadows a longer one sharing its prefix.
  static String _alternation(Iterable<Metatag> metatags) => _escapeAll(
    metatags.expand((tag) => tag.names).toSet(),
  );

  static String _escapeAll(Iterable<String> values) =>
      (values.toList()..sort((a, b) => b.length.compareTo(a.length)))
          .map(RegExp.escape)
          .join('|');
}
