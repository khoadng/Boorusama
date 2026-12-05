// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../widgets/unsaved_changes_scope.dart';

Future<String?> showCreateFavoriteListSheet(BuildContext context) =>
    Kurumi.showAppModalBottomSheet<String>(
      context: context,
      resizeToAvoidBottomInset: true,
      enableDrag: false,
      showDragHandle: false,
      routeSettings: const RouteSettings(name: 'favorite_list_create'),
      builder: (_) => const CreateFavoriteListSheet(),
    );

class CreateFavoriteListSheet extends StatefulWidget {
  const CreateFavoriteListSheet({super.key});

  @override
  State<CreateFavoriteListSheet> createState() =>
      _CreateFavoriteListSheetState();
}

class _CreateFavoriteListSheetState extends State<CreateFavoriteListSheet> {
  final nameController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  void _create() {
    final name = nameController.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.t.favorite_tags;

    return ValueListenableBuilder(
      valueListenable: nameController,
      builder: (context, value, _) => UnsavedChangesScope(
        hasChanges: value.text.trim().isNotEmpty,
        onSave: _create,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KurumiBottomSheetHeader(
              title: strings.picker.new_list,
              closeTooltip: context.t.generic.action.cancel,
              confirmTooltip: context.t.generic.action.ok,
              onClose: () => Navigator.of(context).maybePop(),
              onConfirm: value.text.trim().isEmpty ? null : _create,
              dense: true,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: KurumiTextField(
                autofocus: true,
                controller: nameController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _create(),
                decoration: InputDecoration(
                  hintText: strings.labels.label_hint,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
