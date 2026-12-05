// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../../core/configs/config/providers.dart';
import '../../../../../../core/search/search/widgets.dart';
import '../../../../../../foundation/url_launcher.dart';
import '../../../../configs/providers.dart';
import '../../../../danbooru.dart';
import '../../../../tags/user_metatags/providers.dart';
import '../../../../tags/user_metatags/widgets.dart';

class DanbooruMetatagsSection extends ConsumerWidget {
  const DanbooruMetatagsSection({
    super.key,
    this.onOptionTap,
  });

  final ValueChanged<String>? onOptionTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booruConfig = ref.watchConfigAuth;
    final loginDetails = ref.watch(danbooruLoginDetailsProvider(booruConfig));
    final booru = ref.watch(danbooruProvider);
    final cheatSheet = booru.cheetsheet(booruConfig.url);
    final notifier = ref.watch(danbooruUserMetatagsProvider.notifier);
    final onHelp = switch (loginDetails.hasStrictSFW) {
      true => null,
      false => () => launchExternalUrl(
        Uri.parse(cheatSheet),
        mode: ExternalLaunchMode.platformDefault,
        launcher: ref.read(externalUrlLauncherProvider),
      ),
    };

    return MetatagsSection(
      onOptionTap: onOptionTap,
      pageBuilder: (context, selected, onSelected) => DanbooruMetatagPage(
        selected: selected,
        onSelected: onSelected,
        onHelp: onHelp,
      ),
      userMetatags: ref
          .watch(danbooruUserMetatagsProvider)
          .maybeWhen(
            data: (tags) => tags,
            orElse: () => null,
          ),
      onHelpRequest: onHelp,
      onUserMetatagDeleted: (tag) => notifier.delete(tag),
      onUserMetatagAdded: (tag) => notifier.add(tag.name),
    );
  }
}
