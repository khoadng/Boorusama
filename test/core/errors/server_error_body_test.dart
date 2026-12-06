// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/errors/types.dart';
import 'package:boorusama/core/http/client/src/types/http_utils.dart';

void main() {
  final cases = [
    (
      name: 'a JSON object',
      raw: '{"success":false,"errors":["bad tag"]}',
      kind: JsonErrorBody,
    ),
    (name: 'a JSON array', raw: '[1, 2]', kind: JsonErrorBody),
    (
      name: 'an HTML page',
      raw: '<!DOCTYPE html><html><body><h1>Oops</h1></body></html>',
      kind: HtmlErrorBody,
    ),
    (
      name: 'an HTML fragment',
      raw: '<p>Not found</p>',
      kind: HtmlErrorBody,
    ),
    (name: 'plain text', raw: 'Service Unavailable', kind: TextErrorBody),
    (
      name: 'text that only looks like JSON',
      raw: '{broken',
      kind: TextErrorBody,
    ),
    (name: 'text with a comparison', raw: 'limit < 100', kind: TextErrorBody),
  ];

  for (final c in cases) {
    test('shows ${c.name} as ${c.kind}', () {
      expect(ServerErrorBody.parse(c.raw).runtimeType, c.kind);
    });
  }

  test('HTML drops scripts and styles and keeps the page title', () {
    final body = ServerErrorBody.parse('''
      <html>
        <head><title>Attention Required!</title><style>p {}</style></head>
        <body><script>track()</script><p>Please confirm you are not a robot.</p></body>
      </html>
    ''');

    expect(body, isA<HtmlErrorBody>());
    final html = (body as HtmlErrorBody).html;
    expect(html, contains('<h3>Attention Required!</h3>'));
    expect(html, contains('Please confirm you are not a robot.'));
    expect(html, isNot(contains('track()')));
    expect(html, isNot(contains('p {}')));
  });

  test('JSON is pretty printed and its tokens separate keys from values', () {
    final body = ServerErrorBody.parse(
      '{"error":"bad \\"tag\\"","count":-1.5e3,"ok":null}',
    ) as JsonErrorBody;
    final tokens = body.tokens;

    expect(body.formatted, contains('\n  "error"'));
    expect(tokens.map((t) => t.text).join(), body.formatted);
    expect(
      [
        for (final t in tokens)
          if (t.kind != JsonTokenKind.punctuation &&
              t.kind != JsonTokenKind.whitespace)
            (t.kind, t.text),
      ],
      [
        (JsonTokenKind.key, '"error"'),
        (JsonTokenKind.string, r'"bad \"tag\""'),
        (JsonTokenKind.key, '"count"'),
        (JsonTokenKind.number, '-1500.0'),
        (JsonTokenKind.key, '"ok"'),
        (JsonTokenKind.literal, 'null'),
      ],
    );
  });

  test('a JSON error response without a message keeps valid JSON', () async {
    final result = await tryFetchRemoteData<void>(
      fetcher: () => throw DioException(
        requestOptions: RequestOptions(path: 'https://example.com'),
        response: Response(
          requestOptions: RequestOptions(path: 'https://example.com'),
          statusCode: 422,
          data: {
            'success': false,
            'errors': ['bad tag'],
          },
        ),
      ),
    ).run();

    final message = result.fold((error) => error.message, (_) => '');
    expect(jsonDecode(message), {
      'success': false,
      'errors': ['bad tag'],
    });
  });
}
