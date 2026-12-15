// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../search/options/types.dart';
import '../../../search/options/widgets.dart';

/// Download jobs currently persist only the tags. Never discard a search
/// restriction without telling the user before they create a job.
Future<bool> confirmTagsOnly(
  BuildContext context,
  SearchOptionValues options, {
  bool showSummary = true,
}) async {
  if (options.isEmpty) return true;

  return await showDialog<bool>(
        context: context,
        builder: (context) => KurumiDialog(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(
                  context.t.bulk_downloads.tags_only_title,
                  style: context.kurumiText.title,
                ),
                Text(context.t.bulk_downloads.tags_only_description),
                if (showSummary) SearchOptionsSummary(values: options),
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(context.t.generic.action.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(context.t.bulk_downloads.tags_only_confirm),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ) ??
      false;
}
