// Package imports:
import 'package:flutter_html/flutter_html.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../foundation/html.dart';
import '../errors/server_error_body.dart';

class ServerErrorBodyView extends StatelessWidget {
  const ServerErrorBodyView({
    required this.message,
    super.key,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return switch (ServerErrorBody.parse(message)) {
      TextErrorBody(:final text) => Text(text, textAlign: TextAlign.center),
      HtmlErrorBody(:final html) => _Panel(
        child: AppHtml(
          data: html,
          style: {
            'h3': Style(margin: Margins.only(top: 0, bottom: 8)),
          },
        ),
      ),
      final JsonErrorBody body => _Panel(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SelectableText.rich(
            TextSpan(
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 13,
                height: 1.4,
                color: colorScheme.onSurfaceVariant,
              ),
              children: [
                for (final token in body.tokens)
                  TextSpan(
                    text: token.text,
                    style: _jsonTokenStyle(token.kind, colorScheme),
                  ),
              ],
            ),
          ),
        ),
      ),
    };
  }
}

TextStyle? _jsonTokenStyle(JsonTokenKind kind, ColorScheme colorScheme) =>
    switch (kind) {
      JsonTokenKind.key => TextStyle(color: colorScheme.primary),
      JsonTokenKind.string => TextStyle(color: colorScheme.tertiary),
      JsonTokenKind.number || JsonTokenKind.literal => TextStyle(
        color: colorScheme.secondary,
        fontWeight: FontWeight.w600,
      ),
      JsonTokenKind.punctuation => TextStyle(color: colorScheme.outline),
      JsonTokenKind.whitespace => null,
    };

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Kurumi.themeOf(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }
}
