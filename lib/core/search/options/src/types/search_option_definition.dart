// Project imports:
import 'search_option_values.dart';

sealed class SearchOptionDefinition {
  const SearchOptionDefinition({
    required this.key,
    required this.label,
  });

  final String key;
  final String label;

  bool isDefault(SearchOptionValues values);
}

class SearchOptionChoice {
  const SearchOptionChoice({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;
}

final class PickOneSearchOption extends SearchOptionDefinition {
  const PickOneSearchOption({
    required super.key,
    required super.label,
    required this.choices,
    required this.defaultValue,
  });

  final List<SearchOptionChoice> choices;
  final String defaultValue;

  String selected(SearchOptionValues values) => switch (values.get(key)) {
    final value? when choices.any((c) => c.value == value) => value,
    _ => defaultValue,
  };

  String labelOf(String value) => switch (choices.where(
    (c) => c.value == value,
  )) {
    final matches when matches.isNotEmpty => matches.first.label,
    _ => value,
  };

  @override
  bool isDefault(SearchOptionValues values) => selected(values) == defaultValue;
}

final class ToggleSearchOption extends SearchOptionDefinition {
  const ToggleSearchOption({
    required super.key,
    required super.label,
    required this.defaultValue,
  });

  final bool defaultValue;

  bool isOn(SearchOptionValues values) => switch (values.get(key)) {
    'true' => true,
    'false' => false,
    _ => defaultValue,
  };

  @override
  bool isDefault(SearchOptionValues values) => isOn(values) == defaultValue;
}

extension SearchOptionDefinitionsX on List<SearchOptionDefinition> {
  bool differFromDefaults(SearchOptionValues values) =>
      any((definition) => !definition.isDefault(values));
}
