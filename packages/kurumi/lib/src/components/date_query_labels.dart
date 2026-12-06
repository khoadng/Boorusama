import 'date_query.dart';

/// Phrases for the date query widgets. Each phrase receives dates already
/// formatted for the locale, so a translation controls its own word order.
/// Defaults are English; the app passes its own translations.
class KurumiDateQueryLabels {
  const KurumiDateQueryLabels({
    this.units = const {
      KurumiDateUnit.day: 'Days',
      KurumiDateUnit.month: 'Months',
      KurumiDateUnit.year: 'Years',
    },
    this.onDay = _onDay,
    this.inPeriod = _inPeriod,
    this.before = _before,
    this.after = _after,
    this.range = _range,
    this.hint = _hint,
    this.add = 'Add',
    this.previous,
    this.next,
  });

  final Map<KurumiDateUnit, String> units;
  final String Function(String date) onDay;
  final String Function(String period) inPeriod;
  final String Function(String date) before;
  final String Function(String date) after;
  final String Function(String start, String end) range;

  /// The prompt shown before anything is picked.
  final String Function(KurumiDateUnit unit, bool allowRange) hint;
  final String add;

  /// Tooltips for the page arrows; Flutter's own are used when null.
  final String? previous;
  final String? next;
}

String _onDay(String date) => 'On $date';
String _inPeriod(String period) => 'In $period';
String _before(String date) => 'Before $date';
String _after(String date) => 'After $date';
String _range(String start, String end) => '$start to $end';

String _hint(KurumiDateUnit unit, bool allowRange) {
  final noun = switch (unit) {
    KurumiDateUnit.day => 'day',
    KurumiDateUnit.month => 'month',
    KurumiDateUnit.year => 'year',
  };

  return allowRange ? 'Tap a $noun, then another for a range' : 'Tap a $noun';
}
