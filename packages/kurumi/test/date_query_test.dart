// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kurumi/kurumi.dart';

void main() {
  const day = KurumiDateUnit.day;
  const month = KurumiDateUnit.month;
  const year = KurumiDateUnit.year;
  final may10 = DateTime(2024, 5, 10);
  final may24 = DateTime(2024, 5, 24);

  final tapCases = [
    (
      desc: 'a first tap selects that day',
      current: null,
      picked: may10,
      unit: day,
      expected: KurumiDateOn(may10, day),
    ),
    (
      desc: 'a second tap on an earlier day makes an ordered range',
      current: KurumiDateOn(may24, day),
      picked: may10,
      unit: day,
      expected: KurumiDateBetween(may10, may24, day),
    ),
    (
      desc: 'tapping the selected day again keeps it',
      current: KurumiDateOn(may10, day),
      picked: may10,
      unit: day,
      expected: KurumiDateOn(may10, day),
    ),
    (
      desc: 'a tap after a range starts over',
      current: KurumiDateBetween(may10, may24, day),
      picked: DateTime(2024, 6, 2),
      unit: day,
      expected: KurumiDateOn(DateTime(2024, 6, 2), day),
    ),
    (
      desc: 'a tap moves an After value and keeps its direction',
      current: KurumiDateAfter(may10, day),
      picked: may24,
      unit: day,
      expected: KurumiDateAfter(may24, day),
    ),
    (
      desc: 'a second tap in the year view makes a span of years',
      current: KurumiDateOn(DateTime(2021), year),
      picked: DateTime(2019, 7, 4),
      unit: year,
      expected: KurumiDateBetween(DateTime(2019), DateTime(2021), year),
    ),
    (
      desc: 'a tap in another unit starts over in that unit',
      current: KurumiDateOn(may10, day),
      picked: DateTime(2024, 3, 15),
      unit: month,
      expected: KurumiDateOn(DateTime(2024, 3), month),
    ),
  ];
  for (final c in tapCases) {
    test(c.desc, () {
      expect(KurumiDateQuery.tap(c.current, c.picked, c.unit), c.expected);
    });
  }

  test('without ranges a second tap moves the selection', () {
    expect(
      KurumiDateQuery.tap(
        KurumiDateOn(may24, day),
        may10,
        day,
        allowRange: false,
      ),
      KurumiDateOn(may10, day),
    );
  });

  final unitCases = [
    (
      from: KurumiDateOn(DateTime(2024, 2), month),
      to: day,
      expected: KurumiDateBetween(
        DateTime(2024, 2),
        DateTime(2024, 2, 29),
        day,
      ),
    ),
    (
      from: KurumiDateBetween(may10, may24, day),
      to: month,
      expected: KurumiDateOn(DateTime(2024, 5), month),
    ),
    (
      from: KurumiDateBetween(DateTime(2023, 11), DateTime(2024, 2), month),
      to: year,
      expected: KurumiDateBetween(DateTime(2023), DateTime(2024), year),
    ),
    (
      from: KurumiDateOn(DateTime(2020), year),
      to: month,
      expected: KurumiDateBetween(DateTime(2020), DateTime(2020, 12), month),
    ),
    (
      from: KurumiDateAfter(DateTime(2020), year),
      to: day,
      expected: KurumiDateAfter(DateTime(2020, 12, 31), day),
    ),
    (
      from: KurumiDateBefore(DateTime(2020), year),
      to: day,
      expected: KurumiDateBefore(DateTime(2020), day),
    ),
  ];
  for (final c in unitCases) {
    test('switching to ${c.to.name}s turns ${c.from} into ${c.expected}', () {
      expect(c.from.withUnit(c.to), c.expected);
    });
  }

  final fitCases = [
    (
      value: KurumiDateBetween(DateTime(2019), DateTime(2021, 12, 31), day),
      unit: year,
      fits: true,
    ),
    (
      value: KurumiDateAfter(DateTime(2020, 12, 31), day),
      unit: year,
      fits: true,
    ),
    (value: KurumiDateBefore(DateTime(2024, 5), day), unit: month, fits: true),
    (value: KurumiDateBefore(may10, day), unit: month, fits: false),
    (value: KurumiDateOn(may10, day), unit: year, fits: false),
  ];
  for (final c in fitCases) {
    test('${c.value} ${c.fits ? 'fits' : 'does not fit'} ${c.unit.name}s', () {
      expect(c.value.canShowAs(c.unit), c.fits);
    });
  }

  final cellCases = [
    (value: KurumiDateAfter(may10, day), cell: may10, expected: 'edge'),
    (value: KurumiDateAfter(may10, day), cell: may24, expected: 'inside'),
    (
      value: KurumiDateAfter(may10, day),
      cell: DateTime(2024, 5, 9),
      expected: 'off',
    ),
    (
      value: KurumiDateBefore(may10, day),
      cell: DateTime(2024, 5, 9),
      expected: 'inside',
    ),
    (
      value: KurumiDateBetween(may10, may24, day),
      cell: DateTime(2024, 5, 25),
      expected: 'off',
    ),
    (
      value: KurumiDateOn(DateTime(2024), year),
      cell: may24,
      expected: 'end',
    ),
  ];
  for (final c in cellCases) {
    test('marks ${c.cell} as ${c.expected} for ${c.value}', () {
      expect(c.value.cellState(c.cell).name, c.expected);
    });
  }

  const labels = KurumiDateQueryLabels();
  final formats = KurumiDateFormats('en_US');
  final describeCases = [
    (value: KurumiDateOn(may10, day), expected: 'May 10, 2024'),
    (value: KurumiDateAfter(may10, day), expected: 'After May 10, 2024'),
    (
      value: KurumiDateBetween(may10, may24, day),
      expected: 'May 10 to May 24, 2024',
    ),
    (
      value: KurumiDateBetween(DateTime(2024, 3), DateTime(2024, 6), month),
      expected: 'March to June 2024',
    ),
    (
      value: KurumiDateBetween(DateTime(2023, 11), DateTime(2024, 2), month),
      expected: 'November 2023 to February 2024',
    ),
    (
      value: KurumiDateBetween(DateTime(2019), DateTime(2021), year),
      expected: '2019 to 2021',
    ),
    (value: KurumiDateBefore(DateTime(2020), year), expected: 'Before 2020'),
  ];
  for (final c in describeCases) {
    test('reads ${c.value} back as "${c.expected}"', () {
      expect(formats.describe(c.value, labels), c.expected);
    });
  }

  final scopeCases = [
    (
      value: KurumiDateOn(may10, day),
      expected: ['On May 10', 'Before May 10', 'After May 10'],
    ),
    (
      value: KurumiDateAfter(DateTime(2020), year),
      expected: ['In 2020', 'Before 2020', 'After 2020'],
    ),
  ];
  for (final c in scopeCases) {
    test('offers ${c.expected} for ${c.value}', () {
      expect(
        [
          for (final s in KurumiDateScope.values)
            formats.scope(c.value, s, labels),
        ],
        c.expected,
      );
    });
  }

  group('other locales', () {
    setUpAll(() => initializeDateFormatting('de'));

    final localeCases = [
      (locale: 'de', expected: '10. Mai bis 24. Mai 2024'),
      (locale: 'xx', expected: 'May 10 bis May 24, 2024'),
    ];
    for (final c in localeCases) {
      test('formats dates for ${c.locale} and keeps the translated phrase', () {
        final german = KurumiDateQueryLabels(range: (a, b) => '$a bis $b');

        expect(
          KurumiDateFormats(
            c.locale,
          ).describe(KurumiDateBetween(may10, may24, day), german),
          c.expected,
        );
      });
    }
  });
}
