// Package imports:
import 'package:equatable/equatable.dart';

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
  });

  const Metatag.simple({
    required this.name,
    this.isFree = false,
  }) : description = '',
       example = '',
       isComparable = false,
       group = null,
       aliases = const [];

  final String name;
  final String description;
  final String example;
  final bool isFree;
  final bool isComparable;
  final MetatagGroup? group;
  final List<String> aliases;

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
  ];
}

abstract class MetatagExtractor {
  String? fromString(String value);

  bool hasMetatag(String query);
}
