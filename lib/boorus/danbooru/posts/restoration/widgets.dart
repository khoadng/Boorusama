// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../core/configs/config/providers.dart';
import '../../../../core/posts/position/providers.dart';
import '../../../../core/posts/position/types.dart';
import '../../../../core/posts/position/widgets.dart';
import '../../../../core/search/search/routes.dart';
import '../../../../core/settings/providers.dart';
import 'utils.dart';

class DanbooruSessionRestorePage extends ConsumerWidget {
  const DanbooruSessionRestorePage({
    super.key,
    required this.snapshot,
  });

  final PaginationSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.watchConfigSearch;

    return PageFindingDialog(
      config: PageFinderConfig(
        repository: ref.read(
          defaultPostPageFinderRepoProvider(search),
        ),
        userChunkSize: ref.read(imageListingSettingsProvider).postsPerPage,
      ),
      snapshot: snapshot,
      paginationLimitView: (context) => PaginationLimitView(
        additionalContent: Text(
          'Might not work with tag limits or other complex queries.'.hc,
          textAlign: TextAlign.center,
        ),
        onContinueBrowsing: () {
          goToSearchPage(
            ref,
            tag: buildIdContinuationQuery(snapshot),
          );
        },
      ),
      onSuccess: (location) {
        goToSearchPage(
          ref,
          tag: snapshot.tags,
          position: location.index,
          page: location.page,
        );
      },
    );
  }
}
