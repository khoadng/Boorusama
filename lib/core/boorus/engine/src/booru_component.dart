// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../ddos/solver/types.dart';
import '../../booru/types.dart';
import 'booru_builder.dart';
import 'booru_engine.dart';
import 'booru_repository.dart';

class BooruComponents {
  const BooruComponents({
    required this.parser,
    required this.createBuilder,
    required this.createRepository,
    this.protections = const [],
  });

  final BooruParser parser;
  final BooruBuilder Function() createBuilder;
  final BooruRepository Function(Ref ref) createRepository;
  final List<ProtectionScheme> protections;
}

class BooruRegistry {
  final Map<BooruType, BooruComponents> _components = {};

  void register(BooruType booruType, BooruComponents components) {
    _components[booruType] = components;
  }

  List<ProtectionScheme> get protections => [
    for (final components in _components.values) ...components.protections,
  ];

  BooruParser? getParser(BooruType booruType) {
    return _components[booruType]?.parser;
  }

  BooruEngine createEngine(Booru booru, Ref ref) {
    final type = booru.type;
    final components = _components[type];

    if (components == null) {
      throw Exception('No components registered for booru type: ${booru.type}');
    }

    return BooruEngine(
      booru: booru,
      builder: components.createBuilder(),
      repository: components.createRepository(ref),
    );
  }

  Booru parseFromConfig(String name) {
    final type = _findBooruType(name);

    if (type == BooruType.unknown) {
      throw Exception('Unknown booru: $name');
    }

    final components = _components[type];
    if (components == null) {
      throw Exception('No components registered for booru type: $type');
    }

    return components.parser.parse();
  }

  BooruType _findBooruType(String name) {
    for (final entry in _components.entries) {
      if (entry.key.yamlName == name) {
        return entry.key;
      }
    }
    return BooruType.unknown;
  }
}
