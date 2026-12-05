// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../configs/config/providers.dart';
import 'folded_landing_sections_notifier.dart';

extension LandingSectionRef on WidgetRef {
  bool watchFolded(LandingSection section) => watch(
    foldedLandingSectionsProvider(
      watchConfig.id,
    ).select((sections) => sections.contains(section)),
  );

  FoldedLandingSectionsNotifier get landingFolds =>
      read(foldedLandingSectionsProvider(readConfig.id).notifier);
}

class LandingSectionTitle extends ConsumerWidget {
  const LandingSectionTitle({
    required this.section,
    required this.title,
    super.key,
  });

  final LandingSection section;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Kurumi.themeOf(context);
    final folded = ref.watchFolded(section);

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => ref.landingFolds.toggle(section),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(
              folded ? Symbols.chevron_right : Symbols.expand_more,
              size: 20,
              color: theme.colorScheme.outline,
            ),
            Text(
              title.toUpperCase(),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
