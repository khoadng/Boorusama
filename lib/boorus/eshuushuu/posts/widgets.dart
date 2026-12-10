// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/posts/details_parts/widgets.dart';
import '../../../core/configs/config/providers.dart';
import '../../../core/search/queries/providers.dart';
import '../../../core/search/search/routes.dart';
import '../../../core/search/selected_tags/types.dart';
import 'types.dart';

class EshuushuuInheritedTagsTile extends ConsumerWidget {
  const EshuushuuInheritedTagsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultInheritedTagsTile<EshuushuuPost>(
      onTagTap: (tag) {
        final tagSet = SearchTagSet(
          language: ref.read(queryLanguageProvider(ref.readConfigAuth)),
        )..addText(tag.name);

        goToSearchPage(
          ref,
          tags: tagSet,
        );
      },
    );
  }
}
