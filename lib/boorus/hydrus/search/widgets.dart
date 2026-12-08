// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/configs/config/providers.dart';
import '../../../core/search/options/types.dart';
import '../../../core/search/options/widgets.dart';
import 'providers.dart';
import 'types.dart';

class HydrusSearchOptionsButton extends ConsumerWidget {
  const HydrusSearchOptionsButton({
    required this.controller,
    super.key,
  });

  final SearchOptionsController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fileDomains = ref
        .watch(hydrusFileDomainsProvider(ref.watchConfigAuth))
        .valueOrNull;

    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, values, _) => SearchOptionsButton(
        controller: controller,
        definitions: hydrusSearchOptionDefinitions(
          values,
          t: context.t,
          fileDomains: fileDomains,
        ),
      ),
    );
  }
}
