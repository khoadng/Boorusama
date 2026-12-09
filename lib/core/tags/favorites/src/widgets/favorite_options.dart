// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../../search/options/types.dart';
import '../../../../search/options/widgets.dart';
import '../../../../search/saved/types.dart';

extension FavoriteOptionsRefX on WidgetRef {
  List<String> watchOptionChanges(
    BuildContext context,
    SearchOptionValues values,
  ) => switch (values.isEmpty) {
    true => const [],
    false =>
      watchSearchOptionDefinitions(context, values)?.describeChanges(values) ??
          const [],
  };

  List<String> watchFavoriteOptionChanges(
    BuildContext context,
    SavedSearch search,
  ) => watchOptionChanges(
    context,
    search.optionsOn(watchConfigAuth.booruType.name),
  );
}
