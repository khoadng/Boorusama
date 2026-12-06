// Dart imports:
import 'dart:io';

// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

// Lower this whenever a migration to KurumiIcon removes direct uses. It must
// never go up: add a meaning to the Kurumi icon catalog instead.
const _baseline = 221;

final _directIconUse = RegExp(
  r'''package:material_symbols_icons/|package:font_awesome_flutter/|\bIcons\.''',
);

Directory _repoRoot() {
  var dir = Directory.current.absolute;
  while (!File(p.join(dir.path, 'packages', 'kurumi', 'pubspec.yaml'))
      .existsSync()) {
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError('Run the tests from inside the repository');
    }
    dir = parent;
  }
  return dir;
}

List<String> _filesUsingIconLibraries(Directory root) {
  final kurumi = p.join(root.path, 'packages', 'kurumi');
  return [
    for (final folder in ['lib', 'packages'])
      for (final entity in Directory(
        p.join(root.path, folder),
      ).listSync(recursive: true))
        if (entity is File &&
            entity.path.endsWith('.dart') &&
            !p.isWithin(kurumi, entity.path) &&
            !p.split(entity.path).contains('build') &&
            !p.split(entity.path).contains('.dart_tool') &&
            _directIconUse.hasMatch(entity.readAsStringSync()))
          p.relative(entity.path, from: root.path),
  ]..sort();
}

void main() {
  test(
    'no new code uses icon libraries directly outside the design system',
    () {
      final files = _filesUsingIconLibraries(_repoRoot());

      expect(
        files.length,
        lessThanOrEqualTo(_baseline),
        reason:
            'Use KurumiIcon with KurumiIcons or KurumiBrandIcons instead of '
            'Material Symbols, Material Icons or FontAwesome. Files:\n'
            '${files.join('\n')}',
      );
    },
  );
}
