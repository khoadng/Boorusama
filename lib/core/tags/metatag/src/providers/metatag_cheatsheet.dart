// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../../foundation/url_launcher.dart';
import '../../../../configs/config/providers.dart';
import '../types/metatag_catalog.dart';

extension MetatagCheatsheetX on WidgetRef {
  void Function()? metatagCheatsheetLauncher(MetatagCatalog catalog) =>
      switch (catalog.cheatsheetFor(watchConfigAuth.url)) {
        final url? => () => launchExternalUrl(
          url,
          mode: ExternalLaunchMode.platformDefault,
          launcher: read(externalUrlLauncherProvider),
        ),
        null => null,
      };
}
