// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final today = DateTime(2024, 6, 15);
  late List<KurumiDateQuery> emitted;
  late ValueNotifier<KurumiDateQuery?> value;

  setUp(() {
    emitted = [];
    value = ValueNotifier(null);
  });

  tearDown(() => value.dispose());

  // asText mimics the search bar, which only keeps whole-day text.
  Future<void> mount(
    WidgetTester tester, {
    bool asText = false,
    bool allowBeforeAfter = true,
    ValueChanged<KurumiDateQuery>? onAdd,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ValueListenableBuilder(
          valueListenable: value,
          builder: (context, current, _) => KurumiDateQueryPicker(
            value: current,
            today: today,
            firstDate: DateTime(2023),
            allowBeforeAfter: allowBeforeAfter,
            onAdd: onAdd,
            onChanged: (q) {
              emitted.add(q);
              value.value = asText ? q.withUnit(KurumiDateUnit.day) : q;
            },
          ),
        ),
      ),
    ),
  );

  Finder cell(String label) => find.bySemanticsLabel(label);

  testWidgets('two taps build a range from the shown month', (tester) async {
    await mount(tester);

    await tester.tap(cell('Jun 10, 2024'));
    await tester.pump();
    await tester.tap(cell('Jun 3, 2024'));
    await tester.pump();

    expect(emitted, [
      KurumiDateOn(DateTime(2024, 6, 10), KurumiDateUnit.day),
      KurumiDateBetween(
        DateTime(2024, 6, 3),
        DateTime(2024, 6, 10),
        KurumiDateUnit.day,
      ),
    ]);
    expect(find.text('Jun 3 to Jun 10, 2024'), findsOneWidget);
  });

  testWidgets('days after today cannot be picked', (tester) async {
    await mount(tester);

    await tester.tap(cell('Jun 20, 2024'));
    await tester.pump();

    expect(emitted, isEmpty);
  });

  testWidgets('a value set from outside moves the view to its month', (
    tester,
  ) async {
    await mount(tester);

    value.value = KurumiDateAfter(DateTime(2023, 3, 4), KurumiDateUnit.day);
    await tester.pumpAndSettle();

    expect(find.text('March 2023'), findsOneWidget);
    expect(find.text('After Mar 4, 2023'), findsOneWidget);
    expect(emitted, isEmpty);
  });

  testWidgets('a span of whole years from outside opens on the year view', (
    tester,
  ) async {
    await mount(tester);

    value.value = KurumiDateBetween(
      DateTime(2023),
      DateTime(2024, 12, 31),
      KurumiDateUnit.day,
    );
    await tester.pumpAndSettle();

    expect(find.text('2023 to 2024'), findsOneWidget);
    expect(find.text('2013 – 2024'), findsOneWidget);
  });

  testWidgets('swiping to another month keeps the selection', (tester) async {
    value.value = KurumiDateOn(DateTime(2024, 6, 10), KurumiDateUnit.day);
    await mount(tester);

    await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('May 2024'), findsOneWidget);
    expect(find.text('Jun 10, 2024'), findsOneWidget);
    expect(emitted, isEmpty);
  });

  testWidgets('the read-back menu switches a day to After', (tester) async {
    value.value = KurumiDateOn(DateTime(2024, 6, 10), KurumiDateUnit.day);
    await mount(tester);

    await tester.tap(find.text('Jun 10, 2024'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('After Jun 10'));
    await tester.pumpAndSettle();

    expect(emitted, [
      KurumiDateAfter(DateTime(2024, 6, 10), KurumiDateUnit.day),
    ]);
  });

  testWidgets('add appears after a pick and commits the picked value', (
    tester,
  ) async {
    final added = <KurumiDateQuery>[];
    await mount(tester, onAdd: added.add);

    expect(find.text('Add'), findsNothing);
    await tester.tap(cell('Jun 10, 2024'));
    await tester.pump();
    await tester.tap(find.text('Add'));

    expect(added, [KurumiDateOn(DateTime(2024, 6, 10), KurumiDateUnit.day)]);
  });

  testWidgets('without Before and After the read-back opens no menu', (
    tester,
  ) async {
    value.value = KurumiDateOn(DateTime(2024, 6, 10), KurumiDateUnit.day);
    await mount(tester, allowBeforeAfter: false);

    await tester.tap(find.text('Jun 10, 2024'));
    await tester.pumpAndSettle();

    expect(find.text('After Jun 10'), findsNothing);
  });

  testWidgets('switching to years widens a picked day to its year', (
    tester,
  ) async {
    value.value = KurumiDateOn(DateTime(2024, 6, 10), KurumiDateUnit.day);
    await mount(tester);

    await tester.tap(find.text('Years'));
    await tester.pumpAndSettle();

    expect(emitted, [KurumiDateOn(DateTime(2024), KurumiDateUnit.year)]);
    expect(find.text('2013 – 2024'), findsOneWidget);
  });

  testWidgets('the month view stays on when the value comes back as days', (
    tester,
  ) async {
    value.value = KurumiDateOn(DateTime(2024, 6, 10), KurumiDateUnit.day);
    await mount(tester);

    await tester.tap(find.text('Months'));
    await tester.pumpAndSettle();
    value.value = KurumiDateBetween(
      DateTime(2024, 6),
      DateTime(2024, 6, 30),
      KurumiDateUnit.day,
    );
    await tester.pumpAndSettle();

    expect(find.text('June 2024'), findsOneWidget);
    expect(find.text('Jan'), findsOneWidget);
  });

  testWidgets('moving into a six-week month shows its last week', (
    tester,
  ) async {
    value.value = KurumiDateOn(DateTime(2023, 11, 8), KurumiDateUnit.day);
    await mount(tester);

    await tester.tap(find.byTooltip('Previous page'));
    await tester.pumpAndSettle();
    await tester.tap(cell('Oct 31, 2023'));
    await tester.pump();

    expect(emitted, [
      KurumiDateBetween(
        DateTime(2023, 10, 31),
        DateTime(2023, 11, 8),
        KurumiDateUnit.day,
      ),
    ]);
  });

  testWidgets('a span of months picked by hand stays on the month view', (
    tester,
  ) async {
    value.value = KurumiDateOn(DateTime(2023), KurumiDateUnit.month);
    await mount(tester, asText: true);

    await tester.tap(cell('December 2023'));
    await tester.pumpAndSettle();

    expect(find.text('January to December 2023'), findsOneWidget);
    expect(find.text('2023'), findsOneWidget);
  });
}
