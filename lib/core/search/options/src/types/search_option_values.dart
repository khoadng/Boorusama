// Package imports:
import 'package:equatable/equatable.dart';

class SearchOptionValues extends Equatable {
  const SearchOptionValues([this._values = const {}]);

  static const empty = SearchOptionValues();

  final Map<String, String> _values;

  bool get isEmpty => _values.isEmpty;

  String? get(String key) => _values[key];

  SearchOptionValues copyWithSet(String key, String? value) =>
      SearchOptionValues(
        Map.unmodifiable({
          for (final entry in _values.entries)
            if (entry.key != key) entry.key: entry.value,
          key: ?value,
        }),
      );

  @override
  List<Object?> get props => [_values];
}
