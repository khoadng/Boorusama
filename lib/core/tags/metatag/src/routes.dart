// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../router.dart';

void goToMetatagsPage(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  Kurumi.showAdaptiveBottomSheet(
    context,
    settings: const RouteSettings(
      name: RouterPageConstant.metatags,
    ),
    builder: builder,
  );
}
