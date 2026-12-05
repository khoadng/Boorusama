// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../configs/create/src/pages/unsaved_alert_dialog.dart';

class UnsavedChangesScope extends StatelessWidget {
  const UnsavedChangesScope({
    required this.hasChanges,
    required this.onSave,
    required this.child,
    super.key,
  });

  final bool hasChanges;
  final VoidCallback onSave;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        showDialog<void>(
          context: context,
          builder: (_) => UnsavedAlertDialog(
            onSave: onSave,
            onDiscard: () => Navigator.of(context).pop(),
          ),
        );
      },
      child: child,
    );
  }
}
