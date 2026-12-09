// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import '../../../../tags/metatag/types.dart';
import '../../../histories/types.dart';
import '../../../options/types.dart';
import '../../../queries/types.dart';
import '../../../selected_tags/providers.dart';
import '../../../selected_tags/types.dart';

class SearchPageController extends ChangeNotifier {
  SearchPageController({
    required this.tagsController,
    required this.textMatchers,
    required this.metatagExtractor,
    this.optionsController,
    this.onSearch,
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
  final MetatagExtractor? metatagExtractor;

  final void Function()? onSearch;

  final didSearchOnce = ValueNotifier(false);

  SearchState? _previousState;

  void tapTag(String tag) {
    final operatorPrefix = filterOperator.toString();
    tagsController.addTag(
      TagSearchItem.fromString(
        '$operatorPrefix$tag',
        extractor: metatagExtractor,
      ),
    );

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
    didSearchOnce.value = true;

    tagsController
      ..clear()
      ..addText(tag);
  }

  void skipToResultWithTags(SearchTagSet tags) {
    tagString.value = tags.spaceDelimitedOriginalTags;
    didSearchOnce.value = true;

    tagsController
      ..clear()
      ..merge(tags);
  }

  void search() {
    didSearchOnce.value = true;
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

  void tapRawMetaTag(String tag) => textController.text = metatagQueryText(tag);

  void updateQuery(String query) {
    textController.text = query;
  }

  FilterOperator get filterOperator => getFilterOperator(textController.text);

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
