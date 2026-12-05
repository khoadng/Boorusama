// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../../core/configs/config/providers.dart';
import '../../../../../../core/search/landing/landing.dart';
import '../../../../../../core/tags/tag/providers.dart';
import '../local_providers.dart';
import 'trending_tags.dart';

class TrendingSection extends ConsumerWidget {
  const TrendingSection({
    required this.onTagTap,
    super.key,
  });

  final ValueChanged<String>? onTagTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigFilter;
    final folded = ref.watchFolded(LandingSection.trending);

    return Padding(
      padding: const EdgeInsets.only(
        left: 8,
        right: 8,
        bottom: 8,
      ),
      child: ref
          .watch(top15TrendingTagsProvider(config))
          .when(
            data: (tags) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context),
                if (!folded)
                  TrendingTags(
                    onTagTap: onTagTap,
                    colorBuilder: (context, name) =>
                        ref.watch(tagColorProvider((config.auth, name))),
                    tags: tags,
                  ),
              ],
            ),
            error: (error, stackTrace) => const SizedBox.shrink(),
            loading: () => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context),
                if (!folded)
                  TrendingTagsPlaceholder(
                    tags: ref.watch(top15PlaceholderTagsProvider),
                  ),
              ],
            ),
          ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: LandingSectionTitle(
        section: LandingSection.trending,
        title: context.t.search.trending,
      ),
    );
  }
}
