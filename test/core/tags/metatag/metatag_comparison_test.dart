// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/tags/metatag/types.dart';

void main() {
  const suffixed = MetatagComparison({
    MetatagComparator.greater: '.gt',
    MetatagComparator.atLeast: '.gte',
    MetatagComparator.less: '.lt',
    MetatagComparator.atMost: '.lte',
  });
  const operators = MetatagComparison({
    MetatagComparator.greater: '>',
    MetatagComparator.atLeast: '>=',
    MetatagComparator.less: '<',
    MetatagComparator.atMost: '<=',
  });

  final cases = [
    (
      style: 'suffix',
      comparison: suffixed,
      comparator: MetatagComparator.equal,
      text: 'score:',
    ),
    (
      style: 'suffix',
      comparison: suffixed,
      comparator: MetatagComparator.atLeast,
      text: 'score.gte:',
    ),
    (
      style: 'operator',
      comparison: operators,
      comparator: MetatagComparator.equal,
      text: 'score:',
    ),
    (
      style: 'operator',
      comparison: operators,
      comparator: MetatagComparator.atMost,
      text: 'score<=',
    ),
    (
      style: 'operator',
      comparison: operators,
      comparator: MetatagComparator.greater,
      text: 'score>',
    ),
  ];
  for (final c in cases) {
    test('${c.style} style ${c.comparator.symbol} inserts ${c.text}', () {
      final saved = c.comparison.prefix('score', c.comparator);

      expect(metatagQueryText(saved), c.text);
    });
  }
}
