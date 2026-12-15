// Flutter imports:
import 'package:flutter/foundation.dart';

// Project imports:
import 'search_option_values.dart';

class SearchOptionsController extends ValueNotifier<SearchOptionValues> {
  SearchOptionsController() : super(SearchOptionValues.empty);

  SearchOptionValues _submitted = SearchOptionValues.empty;
  SearchOptionValues get submitted => _submitted;

  VoidCallback? onLiveChange;

  // The picker can change a live result. Restoring a chip only edits the draft.
  void set(String key, String? optionValue) {
    value = value.copyWithSet(key, optionValue);
    _apply(_submitted.copyWithSet(key, optionValue));
  }

  void restore(SearchOptionValues values) {
    if (!values.isEmpty) value = values;
  }

  void submit() => _submitted = value;

  void reset() {
    value = SearchOptionValues.empty;
    _apply(value);
  }

  void _apply(SearchOptionValues options) {
    if (_submitted == options) return;
    _submitted = options;
    onLiveChange?.call();
  }
}
