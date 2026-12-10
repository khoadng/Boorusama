// Project imports:
import '../../../core/search/queries/types.dart';

class GelbooruQueryLanguage extends DefaultQueryLanguage {
  const GelbooruQueryLanguage({super.metatags});

  @override
  List<String> parseQuery(String text) => _splitOutsideBraces(text);

  @override
  List<String> parseInput(String input) => _hasBraceGroup(input.trim())
      ? _splitOutsideBraces(input)
      : super.parseInput(input);
}

bool _hasBraceGroup(String text) {
  var depth = 0;
  for (final char in text.split('')) {
    switch (char) {
      case '{':
        depth++;
      case '}' when depth > 0:
        return true;
    }
  }
  return false;
}

List<String> _splitOutsideBraces(String text) {
  final tags = <String>[];
  final buffer = StringBuffer();
  var depth = 0;

  void flush() {
    if (buffer.isNotEmpty) tags.add(buffer.toString());
    buffer.clear();
  }

  for (final char in text.trim().split('')) {
    switch (char) {
      case '{':
        depth++;
        buffer.write(char);
      case '}':
        if (depth > 0) depth--;
        buffer.write(char);
      case ' ' || '\t' || '\n' || '\r' when depth == 0:
        flush();
      default:
        buffer.write(char);
    }
  }
  flush();

  return tags;
}
