// Package imports:
import 'package:kurumi/kurumi.dart';

// Project imports:
import 'metatag_comparison.dart';

const _day = KurumiDateUnit.day;
final _datePattern = RegExp(r'^(\d{4})(?:-(\d{1,2})(?:-(\d{1,2}))?)?$');

/// A written date and the whole period it covers: `2024` is a year,
/// `2024-05` a month and `2024-05-10` a day.
typedef _Bound = ({DateTime start, DateTime end, KurumiDateUnit unit});

_Bound? _parseBound(String text) => switch (_datePattern.firstMatch(text)) {
  final m? => switch ((
    int.tryParse(m[1] ?? ''),
    m[2] == null ? null : int.tryParse(m[2]!),
    m[3] == null ? null : int.tryParse(m[3]!),
  )) {
    (final y?, null, null) => _boundOf(DateTime(y), KurumiDateUnit.year),
    (final y?, final mo?, null) when _validMonth(mo) => _boundOf(
      DateTime(y, mo),
      KurumiDateUnit.month,
    ),
    (final y?, final mo?, final d?)
        when _validMonth(mo) && d >= 1 && d <= DateTime(y, mo + 1, 0).day =>
      _boundOf(DateTime(y, mo, d), _day),
    _ => null,
  },
  null => null,
};

bool _validMonth(int month) => month >= 1 && month <= 12;

_Bound _boundOf(DateTime date, KurumiDateUnit unit) => (
  start: kurumiPeriodStart(date, unit),
  end: kurumiPeriodEnd(date, unit),
  unit: unit,
);

DateTime _shift(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

String _two(int n) => n.toString().padLeft(2, '0');

String _formatDay(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

String _formatPeriod(DateTime d, KurumiDateUnit unit) => switch (unit) {
  KurumiDateUnit.day => _formatDay(d),
  KurumiDateUnit.month => '${d.year}-${_two(d.month)}',
  KurumiDateUnit.year => '${d.year}',
};

KurumiDateQuery _on(_Bound b) => KurumiDateOn(b.start, b.unit);
KurumiDateQuery _after(DateTime lastExcluded) =>
    KurumiDateAfter(lastExcluded, _day);
KurumiDateQuery _before(DateTime firstExcluded) =>
    KurumiDateBefore(firstExcluded, _day);

/// Reads range-style date values: `2024-05-10`, `a..b`, the open `a..` and
/// `..b`, and the operators `>`, `>=`, `<` and `<=`. Bounds of `..` are
/// inclusive.
KurumiDateQuery? parseDateRange(String text) =>
    switch ((text.split('..'), text)) {
      ([final a, final b], _) when a.isNotEmpty && b.isNotEmpty => switch ((
        _parseBound(a),
        _parseBound(b),
      )) {
        (final a?, final b?) => KurumiDateQuery.between(a.start, b.end, _day),
        _ => null,
      },
      ([final a, ''], _) => _map(a, (b) => _after(_shift(b.start, -1))),
      (['', final b], _) => _map(b, (b) => _before(_shift(b.end, 1))),
      ([_], final t) when t.startsWith('>=') => _map(
        t.substring(2),
        (b) => _after(_shift(b.start, -1)),
      ),
      ([_], final t) when t.startsWith('<=') => _map(
        t.substring(2),
        (b) => _before(_shift(b.end, 1)),
      ),
      ([_], final t) when t.startsWith('>') => _map(
        t.substring(1),
        (b) => _after(b.end),
      ),
      ([_], final t) when t.startsWith('<') => _map(
        t.substring(1),
        (b) => _before(b.start),
      ),
      ([final t], _) => _map(t, _on),
      _ => null,
    };

KurumiDateQuery? _map(String text, KurumiDateQuery Function(_Bound) f) =>
    switch (_parseBound(text)) {
      final b? => f(b),
      null => null,
    };

/// Writes whole days. Months and years become day ranges. Before and After
/// use `<`/`>` with [operators], or open ranges such as `..2023-12-31`
/// without.
String formatDateRange(KurumiDateQuery value, {bool operators = true}) {
  String span(DateTime start, DateTime end) => start == end
      ? _formatDay(start)
      : '${_formatDay(start)}..${_formatDay(end)}';

  return switch ((value, operators)) {
    (KurumiDateOn(:final date, :final unit), _) => span(
      kurumiPeriodStart(date, unit),
      kurumiPeriodEnd(date, unit),
    ),
    (KurumiDateBetween(:final start, :final end, :final unit), _) => span(
      kurumiPeriodStart(start, unit),
      kurumiPeriodEnd(end, unit),
    ),
    (KurumiDateBefore(:final date, :final unit), true) =>
      '<${_formatDay(kurumiPeriodStart(date, unit))}',
    (KurumiDateBefore(:final date, :final unit), false) =>
      '..${_formatDay(_shift(kurumiPeriodStart(date, unit), -1))}',
    (KurumiDateAfter(:final date, :final unit), true) =>
      '>${_formatDay(kurumiPeriodEnd(date, unit))}',
    (KurumiDateAfter(:final date, :final unit), false) =>
      '${_formatDay(_shift(kurumiPeriodEnd(date, unit), 1))}..',
  };
}

/// Reads `a..b` where the day `b` is left out, and a plain date as that
/// day.
KurumiDateQuery? parseDateExclusiveRange(String text) =>
    switch (text.split('..')) {
      [final a, final b] => switch ((_parseBound(a), _parseBound(b))) {
        (final a?, final b?) when b.start.isAfter(a.start) =>
          KurumiDateQuery.between(a.start, _shift(b.start, -1), _day),
        _ => null,
      },
      [final t] => switch (_parseBound(t)) {
        final b? when b.unit == _day => _on(b),
        _ => null,
      },
      _ => null,
    };

/// Writes a day plainly and any longer span as `a..b` with the day after
/// it as `b`. Before and After can't be written, so they keep only their
/// date.
String formatDateExclusiveRange(KurumiDateQuery value) {
  String span(DateTime start, DateTime end) => start == end
      ? _formatDay(start)
      : '${_formatDay(start)}..${_formatDay(_shift(end, 1))}';

  return switch (value) {
    KurumiDateOn(:final date, :final unit) => span(
      kurumiPeriodStart(date, unit),
      kurumiPeriodEnd(date, unit),
    ),
    KurumiDateBetween(:final start, :final end, :final unit) => span(
      kurumiPeriodStart(start, unit),
      kurumiPeriodEnd(end, unit),
    ),
    KurumiDateBefore(:final date) ||
    KurumiDateAfter(:final date) => _formatDay(date),
  };
}

/// Reads a date written after a comparison such as `.gte`, where a plain
/// value may be a whole year or month.
KurumiDateQuery? parseDateComparison(
  MetatagComparator comparator,
  String text,
) => switch (_parseBound(text)) {
  final b? => switch (comparator) {
    MetatagComparator.equal => _on(b),
    MetatagComparator.greater => _after(b.end),
    MetatagComparator.atLeast => _after(_shift(b.start, -1)),
    MetatagComparator.less => _before(b.start),
    MetatagComparator.atMost => _before(_shift(b.end, 1)),
  },
  null => null,
};

/// The comparison and value that express [value]. A range has no single
/// comparison, so it keeps only its start.
(MetatagComparator, String) formatDateComparison(KurumiDateQuery value) =>
    switch (value) {
      KurumiDateOn(:final date, :final unit) => (
        MetatagComparator.equal,
        _formatPeriod(date, unit),
      ),
      KurumiDateBefore(:final date, :final unit) => (
        MetatagComparator.less,
        _formatDay(kurumiPeriodStart(date, unit)),
      ),
      KurumiDateAfter(:final date, :final unit) => (
        MetatagComparator.greater,
        _formatDay(kurumiPeriodEnd(date, unit)),
      ),
      KurumiDateBetween(:final start, :final unit) => (
        MetatagComparator.atLeast,
        _formatDay(kurumiPeriodStart(start, unit)),
      ),
    };

const _relativeUnits = {
  'h': KurumiTimeUnit.hour,
  'd': KurumiTimeUnit.day,
  'w': KurumiTimeUnit.week,
  'mo': KurumiTimeUnit.month,
  'y': KurumiTimeUnit.year,
};
final _relativePattern = RegExp(r'^([<>])(\d+)(h|d|w|mo|y)$');

/// Reads `<3d` (newer than 3 days) and `>2y` (older than 2 years).
KurumiRelativeTime? parseRelativeTime(String text) =>
    switch (_relativePattern.firstMatch(text)) {
      final m? => switch ((int.tryParse(m[2] ?? ''), _relativeUnits[m[3]])) {
        (final n?, final unit?)
            when n >= KurumiRelativeTime.minAmount &&
                n <= KurumiRelativeTime.maxAmount =>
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

String formatRelativeTime(KurumiRelativeTime value) {
  final unit = _relativeUnits.entries
      .firstWhere((e) => e.value == value.unit)
      .key;
  final op = switch (value.direction) {
    KurumiRelativeTimeDirection.newer => '<',
    KurumiRelativeTimeDirection.older => '>',
  };

  return '$op${value.amount}$unit';
}
