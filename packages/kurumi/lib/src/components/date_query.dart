import 'package:equatable/equatable.dart';

enum KurumiDateUnit { day, month, year }

enum KurumiDateScope { on, before, after }

/// How a calendar cell relates to a value: [end] is a picked end, [inside]
/// lies within it, and [edge] is the picked date that a Before or After
/// value leaves out.
enum KurumiDateCellState { off, end, inside, edge }

sealed class KurumiDateQuery extends Equatable {
  const KurumiDateQuery(this.unit);

  factory KurumiDateQuery.single(
    DateTime date,
    KurumiDateUnit unit, {
    KurumiDateScope scope = KurumiDateScope.on,
  }) {
    final normalized = kurumiNormalizeDate(date, unit);

    return switch (scope) {
      KurumiDateScope.on => KurumiDateOn(normalized, unit),
      KurumiDateScope.before => KurumiDateBefore(normalized, unit),
      KurumiDateScope.after => KurumiDateAfter(normalized, unit),
    };
  }

  factory KurumiDateQuery.between(
    DateTime a,
    DateTime b,
    KurumiDateUnit unit,
  ) {
    final (start, end) = (
      kurumiNormalizeDate(a, unit),
      kurumiNormalizeDate(b, unit),
    );

    return switch (start.compareTo(end)) {
      0 => KurumiDateOn(start, unit),
      < 0 => KurumiDateBetween(start, end, unit),
      _ => KurumiDateBetween(end, start, unit),
    };
  }

  final KurumiDateUnit unit;

  DateTime get anchor => switch (this) {
    KurumiDateOn(:final date) ||
    KurumiDateBefore(:final date) ||
    KurumiDateAfter(:final date) => date,
    KurumiDateBetween(:final start) => start,
  };

  KurumiDateScope? get scope => switch (this) {
    KurumiDateOn() => KurumiDateScope.on,
    KurumiDateBefore() => KurumiDateScope.before,
    KurumiDateAfter() => KurumiDateScope.after,
    KurumiDateBetween() => null,
  };

  /// One tap on [picked]: a first tap selects it, a second makes a range, and
  /// a tap after a range starts over. Before and After keep their direction
  /// and move to the new date. Without [allowRange] a second tap moves the
  /// selection instead.
  static KurumiDateQuery tap(
    KurumiDateQuery? current,
    DateTime picked,
    KurumiDateUnit unit, {
    bool allowRange = true,
  }) => switch (current) {
    final c? when c.unit != unit => KurumiDateQuery.single(picked, unit),
    KurumiDateOn(:final date) when allowRange => KurumiDateQuery.between(
      date,
      picked,
      unit,
    ),
    KurumiDateOn() => KurumiDateQuery.single(picked, unit),
    final KurumiDateQuery c && (KurumiDateBefore() || KurumiDateAfter()) =>
      KurumiDateQuery.single(picked, unit, scope: c.scope!),
    KurumiDateBetween() || null => KurumiDateQuery.single(picked, unit),
  };

  KurumiDateQuery withScope(KurumiDateScope scope) =>
      KurumiDateQuery.single(anchor, unit, scope: scope);

  /// Converts to [target]. Spans keep their days when the target lines up
  /// with them (1 May to 31 May becomes May) and widen when it doesn't
  /// (10 May becomes May). Before and After keep their boundary.
  KurumiDateQuery withUnit(KurumiDateUnit target) => switch (this) {
    _ when unit == target => this,
    KurumiDateOn(:final date) => KurumiDateQuery.between(
      kurumiPeriodStart(date, unit),
      kurumiPeriodEnd(date, unit),
      target,
    ),
    KurumiDateBetween(:final start, :final end) => KurumiDateQuery.between(
      kurumiPeriodStart(start, unit),
      kurumiPeriodEnd(end, unit),
      target,
    ),
    KurumiDateBefore(:final date) => KurumiDateBefore(
      kurumiNormalizeDate(kurumiPeriodStart(date, unit), target),
      target,
    ),
    KurumiDateAfter(:final date) => KurumiDateAfter(
      kurumiNormalizeDate(kurumiPeriodEnd(date, unit), target),
      target,
    ),
  };

  /// Whether the same span of time can be shown in [target] units, such as
  /// 1 Jan to 31 Dec 2024 shown as the year 2024.
  bool canShowAs(KurumiDateUnit target) =>
      withUnit(target).withUnit(unit) == this;

  KurumiDateCellState cellState(DateTime cell) {
    final c = kurumiNormalizeDate(cell, unit);

    return switch (this) {
      KurumiDateOn(:final date) when c == date => KurumiDateCellState.end,
      KurumiDateBefore(:final date) ||
      KurumiDateAfter(:final date) when c == date => KurumiDateCellState.edge,
      KurumiDateAfter(:final date) when c.isAfter(date) =>
        KurumiDateCellState.inside,
      KurumiDateBefore(:final date) when c.isBefore(date) =>
        KurumiDateCellState.inside,
      KurumiDateBetween(:final start, :final end) when c == start || c == end =>
        KurumiDateCellState.end,
      KurumiDateBetween(:final start, :final end)
          when c.isAfter(start) && c.isBefore(end) =>
        KurumiDateCellState.inside,
      _ => KurumiDateCellState.off,
    };
  }
}

final class KurumiDateOn extends KurumiDateQuery {
  const KurumiDateOn(this.date, super.unit);

  final DateTime date;

  @override
  List<Object?> get props => [date, unit];
}

/// Everything before [date], leaving [date] itself out.
final class KurumiDateBefore extends KurumiDateQuery {
  const KurumiDateBefore(this.date, super.unit);

  final DateTime date;

  @override
  List<Object?> get props => [date, unit];
}

/// Everything after [date], leaving [date] itself out.
final class KurumiDateAfter extends KurumiDateQuery {
  const KurumiDateAfter(this.date, super.unit);

  final DateTime date;

  @override
  List<Object?> get props => [date, unit];
}

final class KurumiDateBetween extends KurumiDateQuery {
  const KurumiDateBetween(this.start, this.end, super.unit);

  final DateTime start;
  final DateTime end;

  @override
  List<Object?> get props => [start, end, unit];
}

DateTime kurumiNormalizeDate(DateTime date, KurumiDateUnit unit) =>
    switch (unit) {
      KurumiDateUnit.day => DateTime(date.year, date.month, date.day),
      KurumiDateUnit.month => DateTime(date.year, date.month),
      KurumiDateUnit.year => DateTime(date.year),
    };

/// The first day of the [unit] that holds [date].
DateTime kurumiPeriodStart(DateTime date, KurumiDateUnit unit) =>
    kurumiNormalizeDate(date, unit);

/// The last day of the [unit] that holds [date].
DateTime kurumiPeriodEnd(DateTime date, KurumiDateUnit unit) => switch (unit) {
  KurumiDateUnit.day => DateTime(date.year, date.month, date.day),
  KurumiDateUnit.month => DateTime(date.year, date.month + 1, 0),
  KurumiDateUnit.year => DateTime(date.year, 12, 31),
};
