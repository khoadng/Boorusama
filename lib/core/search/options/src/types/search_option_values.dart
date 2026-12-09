// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:equatable/equatable.dart';

class SearchOptionValues extends Equatable {
  const SearchOptionValues([this._values = const {}]);

  factory SearchOptionValues.decode(String? text) {
    if (text == null || text.isEmpty) return empty;

    try {
      return switch (jsonDecode(text)) {
        final Map<String, dynamic> map => SearchOptionValues(
          Map.unmodifiable({
            for (final MapEntry(:key, :value) in map.entries)
              if (value case final String value) key: value,
          }),
        ),
        _ => empty,
      };
    } on FormatException {
      return empty;
    }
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
