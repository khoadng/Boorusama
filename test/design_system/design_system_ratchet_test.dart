// Dart imports:
import 'dart:io';

// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

// Lower a baseline whenever a migration to Kurumi removes uses. It must never
// go up: use the Kurumi replacement named in each case instead.
final _cases = [
  (
    name: 'direct ColorScheme reads',
    pattern: RegExp(r'\bcolorScheme\.'),
    baseline: 749,
    instead: 'context.kurumiColors (KurumiSemanticColors)',
  ),
  (
    name: 'direct TextTheme reads',
    pattern: RegExp(r'\btextTheme\.'),
    baseline: 193,
    instead: 'context.kurumiText (KurumiTextStyles)',
  ),
  (
    name: 'stock alert dialogs',
    pattern: RegExp(r'\bAlertDialog\('),
    baseline: 9,
    instead: 'KurumiAlertDialog or Kurumi.showConfirmDialog',
  ),
  (
    name: 'stock modal bottom sheets',
    pattern: RegExp(r'\bshowModalBottomSheet\b'),
    baseline: 13,
    instead: 'Kurumi.showSheet with KurumiBottomSheet',
  ),
  (
    name: 'stock popup menus',
    pattern: RegExp(r'\bPopupMenuButton\b|\bshowMenu\('),
    baseline: 0,
    instead: 'KurumiPopupMenuButton or KurumiContextMenu',
  ),
  (
    name: 'hex color literals',
    pattern: RegExp(r'\bColor\(0x'),
    baseline: 253,
    instead: 'a KurumiSemanticColors role',
  ),
];

Directory _repoRoot() {
  var dir = Directory.current.absolute;
  while (!File(
    p.join(dir.path, 'packages', 'kurumi', 'pubspec.yaml'),
  ).existsSync()) {
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError('Run the tests from inside the repository');
    }
    dir = parent;
  }
  return dir;
}

Map<String, String> _appSources(Directory root) {
  final kurumi = p.join(root.path, 'packages', 'kurumi');
  return {
    for (final folder in ['lib', 'packages'])
      for (final entity in Directory(
        p.join(root.path, folder),
      ).listSync(recursive: true))
        if (entity is File &&
            entity.path.endsWith('.dart') &&
            !p.isWithin(kurumi, entity.path) &&
            !p.split(entity.path).contains('build') &&
            !p.split(entity.path).contains('.dart_tool'))
          p.relative(entity.path, from: root.path): entity.readAsStringSync(),
  };
}

void main() {
  final sources = _appSources(_repoRoot());

  for (final c in _cases) {
    test('no new code adds ${c.name} outside the design system', () {
      final counts = {
        for (final MapEntry(key: file, value: source) in sources.entries)
          if (c.pattern.allMatches(source).length case final n when n > 0)
            file: n,
      };
      final total = counts.values.fold(0, (sum, n) => sum + n);
      final top =
          (counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
              .take(20)
              .map((e) => '${e.value}  ${e.key}');

      expect(
        total,
        lessThanOrEqualTo(c.baseline),
        reason:
            'Use ${c.instead} instead. Files with the most uses:\n'
            '${top.join('\n')}',
      );
    });
  }
}
