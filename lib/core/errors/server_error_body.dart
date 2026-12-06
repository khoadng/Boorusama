// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:equatable/equatable.dart';
import 'package:html/parser.dart' as html;

sealed class ServerErrorBody {
  factory ServerErrorBody.parse(String raw) {
    final trimmed = raw.trim();

    if (_tryParseJson(trimmed) case final json?) {
      return JsonErrorBody(const JsonEncoder.withIndent('  ').convert(json));
    }

    if (_htmlTag.hasMatch(trimmed)) {
      return HtmlErrorBody(_readableHtml(trimmed));
    }

    return TextErrorBody(trimmed);
  }
}

final class JsonErrorBody with Equatable implements ServerErrorBody {
  const JsonErrorBody(this.formatted);

  final String formatted;

  List<JsonToken> get tokens => tokenizeJson(formatted);

  @override
  List<Object?> get props => [formatted];
}

final class HtmlErrorBody with Equatable implements ServerErrorBody {
  const HtmlErrorBody(this.html);

  final String html;

  @override
  List<Object?> get props => [html];
}

final class TextErrorBody with Equatable implements ServerErrorBody {
  const TextErrorBody(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

enum JsonTokenKind { key, string, number, literal, punctuation, whitespace }

class JsonToken extends Equatable {
  const JsonToken(this.kind, this.text);

  final JsonTokenKind kind;
  final String text;

  @override
  List<Object?> get props => [kind, text];
}

final _htmlTag = RegExp(
  r'<(!doctype|html|head|body|title|div|p|h[1-6]|pre|span|table|form)\b',
  caseSensitive: false,
);

final _jsonToken = RegExp(
  r'("(?:[^"\\]|\\.)*")(\s*:)?'
  r'|(-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)'
  '|(true|false|null)'
  r'|([{}\[\],:])'
  r'|(\s+)',
);

Object? _tryParseJson(String value) {
  if (!(value.startsWith('{') || value.startsWith('['))) return null;

  try {
    return jsonDecode(value);
  } on FormatException {
    return null;
  }
}

String _readableHtml(String value) {
  final document = html.parse(value);
  document
      .querySelectorAll('script, style, noscript, link, meta')
      .forEach((element) => element.remove());

  final title = document.querySelector('title')?.text.trim();
  final body = document.body?.innerHtml.trim() ?? '';

  return switch (title) {
    final title? when title.isNotEmpty && !body.contains(title) =>
      '<h3>${const HtmlEscape().convert(title)}</h3>$body',
    _ => body,
  };
}

List<JsonToken> tokenizeJson(String source) {
  final tokens = <JsonToken>[];
  var index = 0;

  for (final match in _jsonToken.allMatches(source)) {
    if (match.start > index) {
      tokens.add(
        JsonToken(
          JsonTokenKind.punctuation,
          source.substring(index, match.start),
        ),
      );
    }

    switch (match) {
      case _ when match.group(1) != null && match.group(2) != null:
        tokens
          ..add(JsonToken(JsonTokenKind.key, match.group(1)!))
          ..add(JsonToken(JsonTokenKind.punctuation, match.group(2)!));
      case _ when match.group(1) != null:
        tokens.add(JsonToken(JsonTokenKind.string, match.group(1)!));
      case _ when match.group(3) != null:
        tokens.add(JsonToken(JsonTokenKind.number, match.group(3)!));
      case _ when match.group(4) != null:
        tokens.add(JsonToken(JsonTokenKind.literal, match.group(4)!));
      case _ when match.group(5) != null:
        tokens.add(JsonToken(JsonTokenKind.punctuation, match.group(5)!));
      case _:
        tokens.add(JsonToken(JsonTokenKind.whitespace, match.group(0)!));
    }
    index = match.end;
  }

  if (index < source.length) {
    tokens.add(
      JsonToken(JsonTokenKind.punctuation, source.substring(index)),
    );
  }

  return tokens;
}
