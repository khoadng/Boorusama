// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';

// Project imports:
import '../../../../boorus/engine/providers.dart';
import '../../../../configs/config/providers.dart';
import '../types/search_option_definition.dart';
import '../types/search_option_values.dart';
import '../types/search_options_controller.dart';
import 'search_options_button.dart';

extension SearchOptionDefinitionsRefX on WidgetRef {
  List<SearchOptionDefinition>? watchSearchOptionDefinitions(
    BuildContext context,
    SearchOptionValues values,
  ) => watch(
    booruBuilderProvider(watchConfigAuth),
  )?.searchOptionDefinitionsBuilder?.call(context, this, values);

  SearchOptionValues readChangedSearchOptions(
    BuildContext context,
    SearchOptionValues values,
  ) => switch (read(
    booruBuilderProvider(readConfigAuth),
  )?.searchOptionDefinitionsBuilder) {
    final builder? => builder(context, this, values).changedOnly(values),
    null => SearchOptionValues.empty,
  };
}

class ConfigSearchOptionsButton extends ConsumerWidget {
  const ConfigSearchOptionsButton({
    required this.controller,
    super.key,
  });

  final SearchOptionsController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (context, values, _) =>
        switch (ref.watchSearchOptionDefinitions(context, values)) {
          final definitions? => SearchOptionsButton(
            controller: controller,
            definitions: definitions,
          ),
          null => const SizedBox.shrink(),
        },
  );
}

class SearchOptionsSummary extends ConsumerWidget {
  const SearchOptionsSummary({
    required this.values,
    super.key,
  });

  final SearchOptionValues values;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final changes = switch (values.isEmpty) {
      true => const <String>[],
      false =>
        ref
                .watchSearchOptionDefinitions(context, values)
                ?.describeChanges(values) ??
            const <String>[],
    };

    return switch (changes) {
      [] => const SizedBox.shrink(),
      _ => Text(
        changes.join(' · '),
        style: TextStyle(
          fontSize: 12,
          color: Kurumi.themeOf(context).colorScheme.hintColor,
        ),
      ),
    };
  }
}
