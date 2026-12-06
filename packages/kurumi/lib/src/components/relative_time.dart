import 'package:equatable/equatable.dart';

enum KurumiRelativeTimeDirection { newer, older }

enum KurumiTimeUnit { hour, day, week, month, year }

/// "Last 3 days" or "Older than 2 years".
class KurumiRelativeTime extends Equatable {
  const KurumiRelativeTime(this.direction, this.amount, this.unit);

  static const minAmount = 1;
  static const maxAmount = 999;

  final KurumiRelativeTimeDirection direction;
  final int amount;
  final KurumiTimeUnit unit;

  KurumiRelativeTime copyWith({
    KurumiRelativeTimeDirection? direction,
    int? amount,
    KurumiTimeUnit? unit,
  }) => KurumiRelativeTime(
    direction ?? this.direction,
    (amount ?? this.amount).clamp(minAmount, maxAmount),
    unit ?? this.unit,
  );

  KurumiRelativeTime step(int delta) => copyWith(amount: amount + delta);

  @override
  List<Object?> get props => [direction, amount, unit];
}
