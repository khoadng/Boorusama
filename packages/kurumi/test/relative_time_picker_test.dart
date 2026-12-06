// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const lastWeek = KurumiRelativeTime(
    KurumiRelativeTimeDirection.newer,
    1,
    KurumiTimeUnit.week,
  );
  const presets = [
    KurumiRelativeTimePreset(label: 'Last week', value: lastWeek),
    KurumiRelativeTimePreset(
      label: 'Older than a year',
      value: KurumiRelativeTime(
        KurumiRelativeTimeDirection.older,
        1,
        KurumiTimeUnit.year,
      ),
    ),
  ];

  late List<KurumiRelativeTime> changed;
  late List<KurumiRelativeTime> added;

  setUp(() {
    changed = [];
    added = [];
  });

  Future<void> mount(WidgetTester tester, KurumiRelativeTime? value) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KurumiRelativeTimePicker(
              value: value,
              presets: presets,
              onChanged: changed.add,
              onAdd: added.add,
              onPresetSelected: added.add,
            ),
          ),
        ),
      );

  testWidgets('stepping the greyed starting value reports a real value', (
    tester,
  ) async {
    await mount(tester, null);

    await tester.tap(find.byTooltip('More'));

    expect(changed, [
      const KurumiRelativeTime(
        KurumiRelativeTimeDirection.newer,
        2,
        KurumiTimeUnit.week,
      ),
    ]);
  });

  testWidgets('add stays off until there is a value', (tester) async {
    await mount(tester, null);

    await tester.tap(find.text('Add'));

    expect(added, isEmpty);
  });

  testWidgets('the first word flips to older than', (tester) async {
    await mount(
      tester,
      const KurumiRelativeTime(
        KurumiRelativeTimeDirection.newer,
        3,
        KurumiTimeUnit.day,
      ),
    );

    await tester.tap(find.text('Last'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Older than'));
    await tester.pumpAndSettle();

    expect(changed, [
      const KurumiRelativeTime(
        KurumiRelativeTimeDirection.older,
        3,
        KurumiTimeUnit.day,
      ),
    ]);
  });

  testWidgets('the preset matching the value is highlighted and adds itself', (
    tester,
  ) async {
    await mount(tester, lastWeek);

    final row = find.ancestor(
      of: find.text('Last week'),
      matching: find.byType(Semantics),
    );
    expect(
      tester.getSemantics(row.first),
      isSemantics(isSelected: true),
    );

    await tester.tap(find.text('Older than a year'));
    expect(added, [presets.last.value]);
  });

  final stepCases = [
    (amount: 1, delta: -1, expected: 1),
    (amount: 999, delta: 1, expected: 999),
    (amount: 5, delta: 1, expected: 6),
  ];
  for (final c in stepCases) {
    test('stepping ${c.amount} by ${c.delta} gives ${c.expected}', () {
      expect(
        KurumiRelativeTime(
          KurumiRelativeTimeDirection.newer,
          c.amount,
          KurumiTimeUnit.day,
        ).step(c.delta).amount,
        c.expected,
      );
    });
  }
}
