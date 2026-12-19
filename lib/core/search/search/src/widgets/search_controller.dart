// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import '../../../../../foundation/utils/flutter_utils.dart';
import '../../../../tags/metatag/types.dart';
import '../../../histories/types.dart';
import '../../../options/types.dart';
import '../../../selected_tags/providers.dart';
import '../../../selected_tags/types.dart';

typedef SubmittedSearch = ({
  SearchTagSet tagSet,
  SearchOptionValues options,
});

class SearchPageController extends ChangeNotifier {
  SearchPageController({
    required this.tagsController,
    required this.textMatchers,
    this.optionsController,
    this.onSearch,
    this.metatagCatalog,
  });

  final state = ValueNotifier(SearchState.initial);
  final allowSearch = ValueNotifier(false);
  final tagString = ValueNotifier('');
  final focus = FocusNode();
  final suggestionsListbox = KurumiListboxController();
  late final textController = RichTextController(
    matchers: textMatchers,
  );

  final SelectedTagController tagsController;
  final SearchOptionsController? optionsController;
  final List<TextMatcher>? textMatchers;

  final void Function()? onSearch;
  final MetatagCatalog? Function()? metatagCatalog;

  final didSearchOnce = ValueNotifier(false);

  SearchState? _previousState;
  late SearchTagSet _submittedTags;

  SubmittedSearch get submitted => (
    tagSet: _submittedTags,
    options: optionsController?.submitted ?? SearchOptionValues.empty,
  );

  void _submit() {
    _submittedTags = tagsController.tagSet.clone();
    optionsController?.submit();
    didSearchOnce.value = true;
  }

  void tapTag(String tag) {
    final language = tagsController.tagSet.language;
    final target = language.completion(textController.text);
    if (target.before.isNotEmpty) {
      tagsController.addTexts(language.parseInput(target.before));
    }
    tagsController.addText('${target.prefix}$tag');

    textController.clear();
  }

  void tapFavorite(
    List<String> tags,
    SearchOptionValues options, {
    bool typed = false,
  }) {
    switch (typed) {
      case true:
        tags.forEach(tagsController.addTypedTag);
      case false:
        tagsController.addTexts(tags);
    }
    optionsController?.restore(options);

    textController.clear();
  }

  void changeState(SearchState newState) {
    _previousState = state.value;
    state.value = newState;
  }

  void skipToResultWithTag(String tag) {
    tagString.value = tag;
    tagsController
      ..clear()
      ..addText(tag);
    _submit();
  }

  void skipToResultWithTags(SearchTagSet tags) {
    tagString.value = tags.spaceDelimitedOriginalTags;
    tagsController
      ..clear()
      ..merge(tags);
    _submit();
  }

  void search() {
    _submit();
    changeState(SearchState.initial);
    tagString.value = tagsController.rawTagsString;
    onSearch?.call();
  }

  void onQueryChanged(String query) {
    final currentState = state.value;
    final nextState = query.isEmpty
        ? _previousState == SearchState.options
              ? SearchState.options
              : SearchState.initial
        : SearchState.suggestions;

    if (currentState != nextState) {
      changeState(nextState);
    }
  }

  void submit(String value) {
    tagsController.addTypedTag(value);
    textController.clear();
    changeState(SearchState.initial);
  }

  void tapHistoryTag(SearchHistory history) {
    tagsController.addTagFromSearchHistory(history);
    optionsController?.restore(history.options);
  }

  void tapRawMetaTag(String tag) {
    final prefix = metatagQueryText(tag);
    // Put the suggested minimum in the editable query so typing a number
    // in either field keeps the same comparison.
    final numeric =
        metatagCatalog?.call()?.readValue(prefix) is MetatagNumberInput;
    focus.requestFocus();
    textController.setTextAndCollapseSelection(numeric ? '$prefix>=' : prefix);
  }

  void updateQuery(String query) {
    textController.text = query;
  }

  @override
  void dispose() {
    textController.dispose();
    focus.dispose();
    suggestionsListbox.dispose();

    tagString.dispose();

    super.dispose();
  }
}

enum SearchState {
  initial,
  suggestions,
  options,
}

class InheritedSearchPageController extends InheritedWidget {
  const InheritedSearchPageController({
    required this.controller,
    required super.child,
    super.key,
  });

  final SearchPageController controller;

  static SearchPageController of(BuildContext context) {
    final result = context
        .dependOnInheritedWidgetOfExactType<InheritedSearchPageController>();
    if (result == null) {
      throw FlutterError(
        'InheritedSearchPageController.of was called with a context that does not contain a SearchPageController.',
      );
    }
    return result.controller;
  }

  @override
  bool updateShouldNotify(InheritedSearchPageController oldWidget) {
    return oldWidget.controller != controller;
  }
}
