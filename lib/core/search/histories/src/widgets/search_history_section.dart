// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../../core/widgets/widgets.dart';
import '../../../../../foundation/display/media_query_utils.dart';
import '../../../../../foundation/platform.dart';
import '../../../../configs/config/providers.dart';
import '../../../landing/landing.dart';
import '../../../queries/types.dart';
import '../../../options/widgets.dart';
import '../../../selected_tags/types.dart';
import '../data/providers.dart';
import '../types/search_history.dart';

class SearchHistoryError extends ConsumerWidget {
  const SearchHistoryError({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    title: Text(context.t.search.history.unavailable),
    trailing: TextButton(
      onPressed: () => ref.invalidate(searchHistoryRepoProvider),
      child: Text(context.t.generic.action.retry),
    ),
  );
}

class SearchHistorySection extends ConsumerWidget {
  const SearchHistorySection({
    required this.onHistoryTap,
    required this.histories,
    super.key,
    this.onFullHistoryRequested,
    this.maxHistory = 5,
    this.showTime = false,
    this.reverseScheme,
    this.foldable = false,
    this.showOptions = true,
  });

  final ValueChanged<SearchHistory> onHistoryTap;
  final void Function()? onFullHistoryRequested;
  final List<SearchHistory> histories;
  final int maxHistory;
  final bool showTime;
  final bool? reverseScheme;
  final bool foldable;
  final bool showOptions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = context.t.search.history.history;
    final folded = foldable && ref.watchFolded(LandingSection.history);

    return histories.isNotEmpty
        ? RemoveLeftPaddingOnLargeScreen(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.only(left: foldable ? 8 : 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (foldable)
                        LandingSectionTitle(
                          section: LandingSection.history,
                          title: title,
                        )
                      else
                        Text(
                          title.toUpperCase(),
                          style: Kurumi.themeOf(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      if (onFullHistoryRequested case final onPressed?)
                        TextButton.icon(
                          onPressed: onPressed,
                          iconAlignment: IconAlignment.end,
                          icon: const KurumiIcon(
                            KurumiIcons.chevronRight,
                            size: 18,
                          ),
                          label: Text(context.t.generic.action.view_all),
                        ),
                    ],
                  ),
                ),
                if (!folded)
                  ...histories
                      .take(maxHistory)
                      .map(
                        (item) => Material(
                          color: Colors.transparent,
                          child: ListTile(
                            visualDensity: VisualDensity.compact,
                            title: SearchHistoryQueryWidget(
                              history: item,
                              reverseScheme: reverseScheme,
                              showOptions: showOptions,
                            ),
                            contentPadding: const EdgeInsets.only(left: 8),
                            onTap: () => onHistoryTap(item),
                            minTileHeight:
                                ref.watch(appPlatformProvider).isDesktop
                                ? 0
                                : null,
                            subtitle: showTime
                                ? DateTooltip(
                                    date: item.createdAt,
                                    child: Text(
                                      item.createdAt.fuzzify(
                                        locale: Localizations.localeOf(context),
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
              ],
            ),
          )
        : const SizedBox.shrink();
  }
}

class SearchHistoryQueryWidget extends ConsumerWidget {
  const SearchHistoryQueryWidget({
    required this.history,
    super.key,
    this.reverseScheme,
    this.showOptions = true,
  });

  final SearchHistory history;
  final bool? reverseScheme;
  final bool showOptions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigAuth;
    final site = searchSiteOf(config.url);
    final options = history.optionsOn(config.booruType.name, site);
    final texts = switch (history.queryType) {
      QueryType.list => history.queryAsList(),
      _ => [history.query],
    };

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ...texts.map(
          (e) => IgnorePointer(
            child: KurumiCompactChip(
              label: e,
              borderRadius: BorderRadius.circular(8),
              padding: const EdgeInsets.symmetric(
                vertical: 2,
                horizontal: 8,
              ),
              backgroundColor: (reverseScheme ?? false)
                  ? Kurumi.themeOf(context).colorScheme.surface
                  : Kurumi.themeOf(
                      context,
                    ).colorScheme.surfaceContainerHighest,
            ),
          ),
        ),
        if (history.siteUrl.isNotEmpty && history.siteUrl != site)
          Text(
            history.siteUrl,
            style: context.kurumiText.caption,
          ),
        if (showOptions && !options.isEmpty)
          SearchOptionsSummary(values: options),
      ],
    );
  }
}
