import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'date_query.dart';
import 'date_query_labels.dart';

/// Formats dates for the date query widgets in the current locale.
class KurumiDateFormats {
  KurumiDateFormats(String locale)
    : _locale = switch (Intl.verifiedLocale(
        locale,
        DateFormat.localeExists,
        onFailure: (_) => null,
      )) {
        final verified? => verified,
        null => 'en',
      };

  factory KurumiDateFormats.of(BuildContext context) => KurumiDateFormats(
    Localizations.maybeLocaleOf(context)?.toString() ?? 'en',
  );

  final String _locale;

  /// A date at [unit] precision, such as "May 10, 2024", "May 2024" or
  /// "2024". Days leave out the year when [withYear] is false.
  String date(DateTime date, KurumiDateUnit unit, {bool withYear = true}) =>
      switch ((unit, withYear)) {
        (KurumiDateUnit.day, true) => DateFormat.yMMMd(_locale).format(date),
        (KurumiDateUnit.day, false) => DateFormat.MMMd(_locale).format(date),
        (KurumiDateUnit.month, true) => DateFormat.yMMMM(_locale).format(date),
        (KurumiDateUnit.month, false) => DateFormat.LLLL(_locale).format(date),
        (KurumiDateUnit.year, _) => DateFormat.y(_locale).format(date),
      };

  /// The short text inside a calendar cell.
  /// Days and years are bare numbers, as in Flutter's own date picker, so
  /// no locale adds a suffix such as 日 to every cell.
  String cell(DateTime date, KurumiDateUnit unit) => switch (unit) {
    KurumiDateUnit.day => NumberFormat('0', _locale).format(date.day),
    KurumiDateUnit.month => DateFormat.LLL(_locale).format(date),
    KurumiDateUnit.year => NumberFormat('0', _locale).format(date.year),
  };

  /// The title above a page that starts at [first].
  String page(DateTime first, KurumiDateUnit unit) => switch (unit) {
    KurumiDateUnit.day => DateFormat.yMMMM(_locale).format(first),
    KurumiDateUnit.month => DateFormat.y(_locale).format(first),
    KurumiDateUnit.year =>
      '${DateFormat.y(_locale).format(first)} – '
          '${DateFormat.y(_locale).format(DateTime(first.year + 11))}',
  };

  String describe(KurumiDateQuery value, KurumiDateQueryLabels labels) =>
      switch (value) {
        KurumiDateOn(:final date, :final unit) => this.date(date, unit),
        KurumiDateBefore(:final date, :final unit) => labels.before(
          this.date(date, unit),
        ),
        KurumiDateAfter(:final date, :final unit) => labels.after(
          this.date(date, unit),
        ),
        KurumiDateBetween(:final start, :final end, :final unit) =>
          labels.range(
            date(
              start,
              unit,
              withYear: start.year != end.year || unit == KurumiDateUnit.year,
            ),
            date(end, unit),
          ),
      };

  String scope(
    KurumiDateQuery value,
    KurumiDateScope scope,
    KurumiDateQueryLabels labels,
  ) {
    final text = date(
      value.anchor,
      value.unit,
      withYear: value.unit != KurumiDateUnit.day,
    );

    return switch ((scope, value.unit)) {
      (KurumiDateScope.on, KurumiDateUnit.day) => labels.onDay(text),
      (KurumiDateScope.on, _) => labels.inPeriod(text),
      (KurumiDateScope.before, _) => labels.before(text),
      (KurumiDateScope.after, _) => labels.after(text),
    };
  }
}
