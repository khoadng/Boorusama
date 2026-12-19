// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';

// Project imports:
import 'package:boorusama/core/tags/metatag/types.dart';

void main() {
  const day = KurumiDateUnit.day;
  const month = KurumiDateUnit.month;
  const year = KurumiDateUnit.year;
  final may9 = DateTime(2024, 5, 9);
  final may10 = DateTime(2024, 5, 10);
  final may11 = DateTime(2024, 5, 11);
  final may24 = DateTime(2024, 5, 24);

  group('range text', () {
    final readCases = [
      (text: '2024-05-10', expected: KurumiDateOn(may10, day)),
      (
        text: '2024-05-10..2024-05-24',
        expected: KurumiDateBetween(may10, may24, day),
      ),
      (text: '>2024-05-10', expected: KurumiDateAfter(may10, day)),
      (text: '>=2024-05-10', expected: KurumiDateAfter(may9, day)),
      (text: '<2024-05-10', expected: KurumiDateBefore(may10, day)),
      (text: '<=2024-05-10', expected: KurumiDateBefore(may11, day)),
      (text: '2024-05-10..', expected: KurumiDateAfter(may9, day)),
      (text: '..2024-05-10', expected: KurumiDateBefore(may11, day)),
      (text: '2024-02-30', expected: null),
      (text: 'week', expected: null),
    ];
    for (final c in readCases) {
      test('reads ${c.text} as ${c.expected}', () {
        expect(parseDateRange(c.text), c.expected);
      });
    }

    final writeCases = [
      (
        value: KurumiDateOn(DateTime(2024, 5), month),
        operators: true,
        expected: '2024-05-01..2024-05-31',
      ),
      (
        value: KurumiDateBefore(DateTime(2020), year),
        operators: true,
        expected: '<2020-01-01',
      ),
      (
        value: KurumiDateBefore(DateTime(2020), year),
        operators: false,
        expected: '..2019-12-31',
      ),
      (
        value: KurumiDateAfter(DateTime(2020), year),
        operators: true,
        expected: '>2020-12-31',
      ),
      (
        value: KurumiDateAfter(DateTime(2020), year),
        operators: false,
        expected: '2021-01-01..',
      ),
    ];
    for (final c in writeCases) {
      test(
        'writes ${c.value} as ${c.expected} '
        '${c.operators ? 'with' : 'without'} operators',
        () {
          final text = formatDateRange(c.value, operators: c.operators);

          expect(text, c.expected);
          expect(
            parseDateRange(text)?.withUnit(c.value.unit),
            c.value,
            reason: 'the written text reads back as the same span',
          );
        },
      );
    }
  });

  group('ranges with the end left out', () {
    final readCases = [
      (
        text: '2024-05-10..2024-05-25',
        expected: KurumiDateBetween(may10, may24, day),
      ),
      (text: '2024-05-10..2024-05-11', expected: KurumiDateOn(may10, day)),
      (text: '2024-05-10', expected: KurumiDateOn(may10, day)),
      (text: '2024-05-10..2024-05-10', expected: null),
      (text: '>2024-05-10', expected: null),
      (text: '2024-05-10..', expected: null),
    ];
    for (final c in readCases) {
      test('reads ${c.text} as ${c.expected}', () {
        expect(parseDateExclusiveRange(c.text), c.expected);
      });
    }

    final writeCases = [
      (value: KurumiDateOn(may10, day), expected: '2024-05-10'),
      (
        value: KurumiDateBetween(may10, may24, day),
        expected: '2024-05-10..2024-05-25',
      ),
      (
        value: KurumiDateBetween(
          DateTime(2024, 12, 30),
          DateTime(2024, 12, 31),
          day,
        ),
        expected: '2024-12-30..2025-01-01',
      ),
    ];
    for (final c in writeCases) {
      test('writes ${c.value} as ${c.expected}', () {
        expect(formatDateExclusiveRange(c.value), c.expected);
      });
    }
  });

  group('comparison text', () {
    final cases = [
      (
        comparator: MetatagComparator.atLeast,
        text: '2024-05-10',
        expected: KurumiDateAfter(may9, day),
      ),
      (
        comparator: MetatagComparator.equal,
        text: '2024-05',
        expected: KurumiDateOn(DateTime(2024, 5), month),
      ),
      (
        comparator: MetatagComparator.atMost,
        text: '2024',
        expected: KurumiDateBefore(DateTime(2025), day),
      ),
    ];
    for (final c in cases) {
      test('reads ${c.comparator.name} ${c.text} as ${c.expected}', () {
        expect(parseDateComparison(c.comparator, c.text), c.expected);
      });
    }

    test('a whole year is written as just the year', () {
      expect(
        formatDateComparison(KurumiDateOn(DateTime(2024), year)),
        (MetatagComparator.equal, '2024'),
      );
    });
  });

  group('relative time text', () {
    final cases = [
      (
        text: '<3d',
        expected: const KurumiRelativeTime(
          KurumiRelativeTimeDirection.newer,
          3,
          KurumiTimeUnit.day,
        ),
      ),
      (
        text: '>2mo',
        expected: const KurumiRelativeTime(
          KurumiRelativeTimeDirection.older,
          2,
          KurumiTimeUnit.month,
        ),
      ),
      (text: '3d', expected: null),
      (text: '<0d', expected: null),
      (text: '2w..1mo', expected: null),
    ];
    for (final c in cases) {
      test('reads ${c.text} as ${c.expected}', () {
        expect(parseRelativeTime(c.text), c.expected);
        if (c.expected case final value?) {
          expect(formatRelativeTime(value), c.text);
        }
      });
    }
  });

  test('numeric comparisons keep signed scores and leave ranges as text', () {
    final catalog = MetatagCatalog.fromYaml(const {
      'groups': {
        'filter': [
          {
            'name': 'score',
            'value': {'type': 'number'},
          },
        ],
      },
    });
    expect(catalog.readValue('score:')?.isPickable, isTrue);
    final input = catalog.readValue('score:>=-10')! as MetatagNumberInput;
    expect(input.comparator, '>=');
    expect(input.number, '-10');
    expect(catalog.readValue('score:10..20'), isNull);
  });

  group('typed tokens', () {
    final catalog = MetatagCatalog.fromYaml(
      const {
        'groups': {
          'filter': [
            {
              'name': 'date',
              'aliases': ['when'],
              'value': {'type': 'date', 'syntax': 'range'},
            },
            {
              'name': 'stamp',
              'value': {'type': 'date', 'syntax': 'suffix'},
            },
            {
              'name': 'span',
              'value': {'type': 'date', 'syntax': 'open-range'},
            },
            {
              'name': 'age',
              'value': {'type': 'relative-time'},
            },
            {
              'name': 'day',
              'value': {
                'type': 'date',
                'syntax': 'exclusive-range',
                'units': ['day'],
              },
            },
            {'name': 'score'},
          ],
        },
      },
      comparison: const MetatagComparison({
        MetatagComparator.greater: '.gt',
        MetatagComparator.atLeast: '.gte',
        MetatagComparator.less: '.lt',
        MetatagComparator.atMost: '.lte',
      }),
    );

    test('a bare name opens an empty picker', () {
      final input = catalog.readValue('date:');

      expect(input, isA<MetatagDateInput>());
      expect(input?.isPickable, isTrue);
    });

    test('text a picker cannot show leaves the plain suggestions', () {
      expect(catalog.readValue('date:yesterday')?.isPickable, isFalse);
    });

    final missCases = ['score:>10', 'dates:2024-05-10', 'datex'];
    for (final text in missCases) {
      test('$text is not read as a picker value', () {
        expect(catalog.readValue(text), isNull);
      });
    }

    final writeCases = [
      (
        text: 'date:2024-05-10',
        value: KurumiDateOn(DateTime(2024, 5), month),
        expected: 'date:2024-05-01..2024-05-31',
      ),
      (
        text: 'WHEN:',
        value: KurumiDateAfter(may10, day),
        expected: 'WHEN:>2024-05-10',
      ),
      (
        text: 'stamp.gte:2024-05-10',
        value: KurumiDateBefore(may10, day),
        expected: 'stamp.lt:2024-05-10',
      ),
      (
        text: 'stamp:',
        value: KurumiDateOn(may10, day),
        expected: 'stamp:2024-05-10',
      ),
      (
        text: 'span:',
        value: KurumiDateBefore(DateTime(2020), year),
        expected: 'span:..2019-12-31',
      ),
    ];
    for (final c in writeCases) {
      test('picking ${c.value} after ${c.text} gives ${c.expected}', () {
        final input = catalog.readValue(c.text);

        expect(
          switch (input) {
            final MetatagDateInput input => input.write(c.value),
            _ => null,
          },
          c.expected,
        );
      });
    }

    test(
      'a site with only closed ranges offers days without Before or After',
      () {
        final format = switch (catalog.readValue('day:')) {
          final MetatagDateInput input => input.format,
          _ => null,
        };

        expect(format?.allowBeforeAfter, isFalse);
        expect(format?.units, [day]);
      },
    );

    test('a comparison in the name is read back into the picker', () {
      expect(
        switch (catalog.readValue('stamp.gte:2024-05-10')) {
          final MetatagDateInput input => input.value,
          _ => null,
        },
        KurumiDateAfter(may9, day),
      );
    });

    test('a relative time is written back with its name', () {
      final input = catalog.readValue('age:<1w');

      expect(
        switch (input) {
          final MetatagRelativeTimeInput input => input.write(
            const KurumiRelativeTime(
              KurumiRelativeTimeDirection.older,
              2,
              KurumiTimeUnit.year,
            ),
          ),
          _ => null,
        },
        'age:>2y',
      );
    });
  });
}
