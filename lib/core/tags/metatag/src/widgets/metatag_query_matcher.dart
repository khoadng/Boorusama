// Package imports:
import 'package:kurumi/material.dart';
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import '../types/metatag_highlighter.dart';
import 'metatag_container.dart';

class MetatagQueryMatcher extends FunctionMatcher {
  MetatagQueryMatcher(MetatagHighlighter highlighter)
    : super(
        finder: (context) => highlighter.find(context.fullText),
        spanBuilder: (candidate) => buildMetatagSpan(candidate.text),
      );
}

InlineSpan buildMetatagSpan(String text) => WidgetSpan(
  alignment: PlaceholderAlignment.middle,
  child: MetatagContainer(tag: text),
);
