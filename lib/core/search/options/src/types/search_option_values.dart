// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:equatable/equatable.dart';

class SearchOptionValues extends Equatable {
  const SearchOptionValues([this._values = const {}]);

  factory SearchOptionValues.decode(String? text) {
    try {
      return SearchOptionValues.parse(text ?? '');
    } on FormatException {
      return empty;
    }
  }

  /// Persisted options must not silently lose a restrictive filter.
  factory SearchOptionValues.parse(String text) {
    if (text.isEmpty) return empty;
    final map = jsonDecode(text);
    if (map is! Map<String, dynamic> ||
        map.values.any((value) => value is! String)) {
      throw const FormatException('Invalid search options');
    }
    return SearchOptionValues(Map<String, String>.unmodifiable(map));
  }

  static const empty = SearchOptionValues();

  final Map<String, String> _values;

  bool get isEmpty => _values.isEmpty;

  String? get(String key) => _values[key];

  String encode() => switch (_values.keys.toList()..sort()) {
    [] => '',
    final keys => jsonEncode({for (final key in keys) key: _values[key]}),
  };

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
