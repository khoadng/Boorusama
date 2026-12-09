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

  String valueLabel(SearchOptionValues values);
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

  @override
  String valueLabel(SearchOptionValues values) => labelOf(selected(values));
}

final class ToggleSearchOption extends SearchOptionDefinition {
  const ToggleSearchOption({
    required super.key,
    required super.label,
    required this.defaultValue,
    required this.onLabel,
    required this.offLabel,
  });

  final bool defaultValue;
  final String onLabel;
  final String offLabel;

  bool isOn(SearchOptionValues values) => switch (values.get(key)) {
    'true' => true,
    'false' => false,
    _ => defaultValue,
  };

  @override
  bool isDefault(SearchOptionValues values) => isOn(values) == defaultValue;

  @override
  String valueLabel(SearchOptionValues values) =>
      isOn(values) ? onLabel : offLabel;
}

extension SearchOptionDefinitionsX on List<SearchOptionDefinition> {
  bool differFromDefaults(SearchOptionValues values) =>
      any((definition) => !definition.isDefault(values));

  SearchOptionValues changedOnly(SearchOptionValues values) =>
      SearchOptionValues(
        Map.unmodifiable({
          for (final definition in this)
            if (!definition.isDefault(values))
              definition.key: ?values.get(definition.key),
        }),
      );

  List<String> describeChanges(SearchOptionValues values) => [
    for (final definition in this)
      if (!definition.isDefault(values))
        '${definition.label}: ${definition.valueLabel(values)}',
  ];
}
