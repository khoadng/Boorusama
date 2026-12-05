// Package imports:
import 'package:kurumi/cupertino.dart';

// Project imports:
import 'sync_data_page.dart';

void goToSyncDataPage(
  BuildContext context, {
  required TransferMode mode,
}) {
  Navigator.of(context, rootNavigator: true).push(
    CupertinoPageRoute(
      builder: (context) => SyncDataPage(
        mode: mode,
      ),
    ),
  );
}
