import 'package:kurumi/kurumi.dart';

/// Playground-only stand-in for the app's metatag syntax, so the widgets can
/// be driven by text the same way the search bar will drive them.
sealed class DateInput {
  const DateInput();

  static DateInput parse(String text) => switch (text.trim()) {
    final t when t.startsWith('age:') => AgeInput(
      t.substring(4),
      parseAge(t.substring(4)),
    ),
    final t when t.startsWith('date:') => DateValueInput(
      t.substring(5),
      parseDateValue(t.substring(5)),
    ),
    _ => const OtherInput(),
  };
}

final class AgeInput extends DateInput {
  const AgeInput(this.raw, this.age);
  final String raw;
  final KurumiRelativeTime? age;
}

final class DateValueInput extends DateInput {
  const DateValueInput(this.raw, this.query);
  final String raw;
  final KurumiDateQuery? query;
}

final class OtherInput extends DateInput {
  const OtherInput();
}

const _day = KurumiDateUnit.day;
final _dayPattern = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$');

DateTime? _parseDay(String s) => switch (_dayPattern.firstMatch(s)) {
  final m? => switch ((
    int.tryParse(m[1]!),
    int.tryParse(m[2]!),
    int.tryParse(m[3]!),
  )) {
    (final y?, final mo?, final d?)
        when mo >= 1 && mo <= 12 && d >= 1 && d <= 31 =>
      DateTime(y, mo, d),
    _ => null,
  },
  null => null,
};

DateTime _shift(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

KurumiDateQuery? parseDateValue(String raw) => switch (raw.split('..')) {
  [final s] when s.startsWith('>=') => switch (_parseDay(s.substring(2))) {
    final d? => KurumiDateAfter(_shift(d, -1), _day),
    null => null,
  },
  [final s] when s.startsWith('<=') => switch (_parseDay(s.substring(2))) {
    final d? => KurumiDateBefore(_shift(d, 1), _day),
    null => null,
  },
  [final s] when s.startsWith('>') => switch (_parseDay(s.substring(1))) {
    final d? => KurumiDateAfter(d, _day),
    null => null,
  },
  [final s] when s.startsWith('<') => switch (_parseDay(s.substring(1))) {
    final d? => KurumiDateBefore(d, _day),
    null => null,
  },
  [final s] => switch (_parseDay(s)) {
    final d? => KurumiDateOn(d, _day),
    null => null,
  },
  [final a, final b] => switch ((_parseDay(a), _parseDay(b))) {
    (final s?, final e?) => KurumiDateQuery.between(s, e, _day),
    _ => null,
  },
  _ => null,
};

String _fmt(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Writes whole-day text: months and years become day ranges, and Before or
/// After use the day just outside the picked period.
String formatDateValue(KurumiDateQuery q) => switch (q) {
  KurumiDateOn(:final date, unit: KurumiDateUnit.day) => _fmt(date),
  KurumiDateOn(:final date, :final unit) =>
    '${_fmt(kurumiPeriodStart(date, unit))}..${_fmt(kurumiPeriodEnd(date, unit))}',
  KurumiDateBefore(:final date, :final unit) =>
    '<${_fmt(kurumiPeriodStart(date, unit))}',
  KurumiDateAfter(:final date, :final unit) =>
    '>${_fmt(kurumiPeriodEnd(date, unit))}',
  KurumiDateBetween(:final start, :final end, :final unit) =>
    '${_fmt(kurumiPeriodStart(start, unit))}..${_fmt(kurumiPeriodEnd(end, unit))}',
};

const _ageUnits = {
  'h': KurumiTimeUnit.hour,
  'd': KurumiTimeUnit.day,
  'w': KurumiTimeUnit.week,
  'mo': KurumiTimeUnit.month,
  'y': KurumiTimeUnit.year,
};
final _agePattern = RegExp(r'^([<>])(\d+)(h|d|w|mo|y)$');

KurumiRelativeTime? parseAge(String raw) =>
    switch (_agePattern.firstMatch(raw)) {
      final m? => switch ((int.tryParse(m[2]!), _ageUnits[m[3]])) {
        (final n?, final unit?) when n >= KurumiRelativeTime.minAmount =>
          KurumiRelativeTime(
            m[1] == '<'
                ? KurumiRelativeTimeDirection.newer
                : KurumiRelativeTimeDirection.older,
            n,
            unit,
          ),
        _ => null,
      },
      null => null,
    };

String formatAge(KurumiRelativeTime age) {
  final unit = _ageUnits.entries.firstWhere((e) => e.value == age.unit).key;
  final op = switch (age.direction) {
    KurumiRelativeTimeDirection.newer => '<',
    KurumiRelativeTimeDirection.older => '>',
  };

  return '$op${age.amount}$unit';
}
