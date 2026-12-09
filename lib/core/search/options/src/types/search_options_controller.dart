// Flutter imports:
import 'package:flutter/foundation.dart';

// Project imports:
import 'search_option_values.dart';

class SearchOptionsController extends ValueNotifier<SearchOptionValues> {
  SearchOptionsController() : super(SearchOptionValues.empty);

  void set(String key, String? optionValue) {
    value = value.copyWithSet(key, optionValue);
  }

  void restore(SearchOptionValues values) {
    if (values.isEmpty) return;

    value = values;
  }

  void reset() {
    value = SearchOptionValues.empty;
  }
}
