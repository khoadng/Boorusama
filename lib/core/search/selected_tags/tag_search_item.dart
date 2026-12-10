// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../queries/types.dart';

class TagSearchItem extends Equatable {
  const TagSearchItem({
    required this.parsed,
    this.category,
  });

  final ParsedTag parsed;
  final String? category;

  String get originalTag => parsed.raw;
  String get tag => parsed.display;
  String get bareTag => parsed.bare;
  FilterOperator get operator => parsed.operator;
  String get operatorSymbol => parsed.operatorSymbol;
  String? get metatag => parsed.metatag;
  String get metatagSeparator => parsed.metatagSeparator;
  bool get isExpression => parsed.isExpression;

  @override
  List<Object?> get props => [parsed, category];

  @override
  String toString() => originalTag;
}
