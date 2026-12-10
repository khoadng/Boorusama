// Project imports:
import '../../../core/search/queries/types.dart';

class GelbooruV2QueryLanguage extends DefaultQueryLanguage {
  const GelbooruV2QueryLanguage({super.metatags});

  @override
  List<String> parseQuery(String text) => _splitKeepingOrGroups(text);

  @override
  List<String> parseInput(String input) => _orGroups(input.trim()).isNotEmpty
      ? _splitKeepingOrGroups(input)
      : super.parseInput(input);
}

List<(int, int)> _orGroups(String text) {
  final groups = <(int, int)>[];
  var depth = 0;
  var start = 0;

  for (var i = 0; i < text.length; i++) {
    switch (text[i]) {
      case '(':
        if (depth == 0) start = i;
        depth++;
      case ')' when depth > 0:
        depth--;
        if (depth == 0 && text.substring(start, i + 1).contains('~')) {
          groups.add((start, i + 1));
        }
    }
  }

  return groups;
}

List<String> _splitKeepingOrGroups(String text) {
  final trimmed = text.trim();
  final groups = _orGroups(trimmed);
  final tags = <String>[];
  final buffer = StringBuffer();

  void flush() {
    if (buffer.isNotEmpty) tags.add(buffer.toString());
    buffer.clear();
  }

  var i = 0;
  while (i < trimmed.length) {
    if (groups.where((g) => g.$1 == i).firstOrNull case final group?) {
      buffer.write(trimmed.substring(group.$1, group.$2));
      i = group.$2;
      continue;
    }

    final char = trimmed[i];
    if (char.trim().isEmpty) {
      flush();
    } else {
      buffer.write(char);
    }
    i++;
  }
  flush();

  return tags;
}
