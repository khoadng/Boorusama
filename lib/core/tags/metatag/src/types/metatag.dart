// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import 'metatag_value.dart';

enum MetatagGroup {
  filter,
  people,
  collection,
  count,
  result,
}

class Metatag extends Equatable {
  const Metatag({
    required this.name,
    this.description = '',
    this.example = '',
    this.isFree = false,
    this.isComparable = false,
    this.group,
    this.aliases = const [],
    this.value,
  });

  const Metatag.simple({
    required this.name,
    this.isFree = false,
  }) : description = '',
       example = '',
       isComparable = false,
       group = null,
       aliases = const [],
       value = null;

  final String name;
  final String description;
  final String example;
  final bool isFree;
  final bool isComparable;
  final MetatagGroup? group;
  final List<String> aliases;

  /// What the value means, when the search screen can offer a picker for it.
  final MetatagValueFormat? value;

  Iterable<String> get names => [name, ...aliases];

  @override
  List<Object?> get props => [
    name,
    description,
    example,
    isFree,
    isComparable,
    group,
    aliases,
    value,
  ];
}

abstract class MetatagExtractor {
  String? fromString(String value);

  bool hasMetatag(String query);
}
