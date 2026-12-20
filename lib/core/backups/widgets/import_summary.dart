import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';

class ImportSummary extends StatelessWidget {
  const ImportSummary({required this.selected, required this.total, super.key});

  final int selected;
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = context.t.settings.backup_and_restore;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(
          t.selection(selected: selected, total: total),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Text(t.records, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

String importEffect(BuildContext context, String id) {
  final t = context.t.settings.backup_and_restore;
  return switch (id) {
    'profiles' || 'settings' || 'search_histories' || 'downloads' => t.replace,
    'bookmarks' || 'favorite_tags' || 'blacklisted_tags' => t.merge,
    _ => '',
  };
}
