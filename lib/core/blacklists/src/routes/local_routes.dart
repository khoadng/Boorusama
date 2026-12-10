// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import '../../../router.dart';
import '../../../search/search/widgets.dart';

void goToBlacklistedTagsSearchPage(
  BuildContext context, {
  required void Function(List<String> tags, String currentQuery) onSelectDone,
  List<String>? initialTags,
}) {
  showDialog(
    context: context,
    routeSettings: const RouteSettings(
      name: RouterPageConstant.blacklistedSearch,
    ),
    builder: (c) {
      return SelectedTagEditDialog(
        initialText: initialTags?.join(' ') ?? '',
        onUpdated: (tag) {
          if (tag.isNotEmpty) {
            onSelectDone([], tag.trim());
          }
        },
      );
    },
  );
}
