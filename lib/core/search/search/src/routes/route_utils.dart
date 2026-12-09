// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../configs/config/types.dart';
import '../../../../router.dart';
import '../../../options/types.dart';
import '../../../selected_tags/types.dart';
import '../views/simple_tag_search_view.dart';
import 'params.dart';

void goToSearchPage(
  WidgetRef ref, {
  String? tag,
  //FIXME: migrate to SearchTagSet instead of String
  SearchTagSet? tags,
  int? page,
  int? position,
  bool? fromSearchBar,
  String? order,
  SearchOptionValues options = SearchOptionValues.empty,
}) {
  ref.router.push(
    Uri(
      path: '/search',
      queryParameters: switch (SearchParams(
        query: tag,
        tags: tags,
        page: page,
        scrollPosition: position,
        fromSearchBar: fromSearchBar,
        order: order,
        options: options,
      ).toQueryParams()) {
        final params when params.isNotEmpty => params,
        _ => null,
      },
    ).toString(),
  );
}

void goToQuickSearchPage(
  BuildContext context, {
  required WidgetRef ref,
  required void Function(String tag, bool isRaw) onSelected,
  bool ensureValidTag = false,
  bool showInputSelector = true,
  BooruConfigAuth? initialConfig,
  Widget Function(String text)? floatingActionButton,
  void Function(BuildContext context, String text, bool isRaw)? onSubmitted,
  Widget Function(TextEditingController controller)? emptyBuilder,
}) {
  showSimpleTagSearchView(
    context,
    settings: const RouteSettings(
      name: RouterPageConstant.quickSearch,
    ),
    ensureValidTag: ensureValidTag,
    floatingActionButton: floatingActionButton,
    builder: (_, isMobile) => isMobile
        ? SimpleTagSearchView(
            initialConfig: initialConfig,
            showInputSelector: showInputSelector,
            onSubmitted: onSubmitted,
            ensureValidTag: ensureValidTag,
            floatingActionButton: floatingActionButton != null
                ? (text) => floatingActionButton.call(text)
                : null,
            onSelected: onSelected,
            emptyBuilder: emptyBuilder,
          )
        : SimpleTagSearchView(
            initialConfig: initialConfig,
            showInputSelector: showInputSelector,
            onSubmitted: onSubmitted,
            backButton: IconButton(
              splashRadius: 16,
              onPressed: () => Navigator.of(context).pop(),
              icon: const KurumiIcon(KurumiIcons.back),
            ),
            ensureValidTag: ensureValidTag,
            onSelected: onSelected,
            emptyBuilder: emptyBuilder,
          ),
  );
}
