// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../foundation/clipboard.dart';
import '../../../../../foundation/info/package_info.dart';
import '../../../../search/queries/providers.dart';
import '../../../../search/saved/types.dart';
import '../types/favorite_transfer.dart';
import '../widgets/unsaved_changes_scope.dart';

class FavoriteExportSheet extends ConsumerStatefulWidget {
  const FavoriteExportSheet({
    required this.favorites,
    this.thisSiteOnly = false,
    super.key,
  });

  final List<SavedSearch> favorites;
  final bool thisSiteOnly;

  @override
  ConsumerState<FavoriteExportSheet> createState() =>
      _FavoriteExportSheetState();
}

class _FavoriteExportSheetState extends ConsumerState<FavoriteExportSheet> {
  var format = FavoriteExportFormat.everything;

  String get _text => encodeFavorites(
    widget.favorites,
    format: format,
    appVersion: ref.read(appVersionProvider),
  );

  Future<void> _copy() async {
    final text = _text;
    final message = context.t.generic.copied;
    Navigator.of(context).pop();
    await AppClipboard.copyAndToast(context, text, message: message);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final strings = context.t.favorite_tags.transfer;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KurumiBottomSheetHeader(
          title: strings.export_title,
          closeTooltip: context.t.generic.action.cancel,
          confirmTooltip: context.t.post.action.copy,
          onClose: () => Navigator.of(context).maybePop(),
          onConfirm: widget.favorites.isEmpty ? null : _copy,
          dense: true,
        ),
        KurumiRadioGroup<FavoriteExportFormat>(
          groupValue: format,
          onChanged: (value) {
            if (value != null) setState(() => format = value);
          },
          child: Column(
            children: [
              _FormatTile(
                value: FavoriteExportFormat.everything,
                title: strings.everything,
                subtitle: strings.everything_description,
              ),
              _FormatTile(
                value: FavoriteExportFormat.namesOnly,
                title: strings.names_only,
                subtitle: strings.names_only_description,
              ),
            ],
          ),
        ),
        _PreviewHeader(
          trailing: [
            if (widget.thisSiteOnly)
              context.t.favorite_tags.filter.this_site
            else
              context.t.favorite_tags.filter.all_sites,
            context.t.favorite_tags.labels.favorite_count(
              n: widget.favorites.length,
            ),
          ].join(' · '),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _text,
            maxLines: 6,
            overflow: TextOverflow.fade,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.hintColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _FormatTile extends StatelessWidget {
  const _FormatTile({
    required this.value,
    required this.title,
    required this.subtitle,
  });

  final FavoriteExportFormat value;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return RadioListTile(
      value: value,
      dense: true,
      activeColor: colorScheme.primary,
      title: Text(title, style: const TextStyle(fontSize: 14)),
      subtitle: Text(subtitle, style: TextStyle(color: colorScheme.outline)),
    );
  }
}

class FavoriteImportSheet extends ConsumerStatefulWidget {
  const FavoriteImportSheet({required this.favorites, super.key});

  final List<SavedSearch> favorites;

  @override
  ConsumerState<FavoriteImportSheet> createState() =>
      _FavoriteImportSheetState();
}

class _FavoriteImportSheetState extends ConsumerState<FavoriteImportSheet> {
  final textController = TextEditingController();
  late final _existing = SavedSearchImportIndex(widget.favorites);

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  void _import(FavoriteImport parsed) {
    if (parsed.drafts.isEmpty) return;
    Navigator.of(context).pop(parsed.drafts);
  }

  Future<void> _paste() async {
    final text = await AppClipboard.paste('text/plain');
    if (text == null || text.isEmpty) return;
    textController.text = text;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final strings = context.t.favorite_tags.transfer;
    final media = MediaQuery.of(context);
    final maxHeight =
        (media.size.height -
            media.viewInsets.bottom -
            media.padding.top -
            kToolbarHeight) *
        0.9;

    return ValueListenableBuilder(
      valueListenable: textController,
      builder: (context, value, _) {
        final parsed = FavoriteImport.parse(value.text);

        return UnsavedChangesScope(
          hasChanges: value.text.trim().isNotEmpty,
          onSave: () => _import(parsed),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KurumiBottomSheetHeader(
                  title: strings.import_title,
                  closeTooltip: context.t.generic.action.cancel,
                  confirmTooltip: context.t.settings.backup_and_restore.import,
                  onClose: () => Navigator.of(context).maybePop(),
                  onConfirm: parsed.drafts.isEmpty
                      ? null
                      : () => _import(parsed),
                  dense: true,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: KurumiTextField(
                    controller: textController,
                    minLines: 3,
                    maxLines: 4,
                    style: theme.textTheme.bodySmall,
                    decoration: InputDecoration(
                      hintText: strings.paste_hint,
                      hintMaxLines: 3,
                      suffixIcon: value.text.isEmpty
                          ? TextButton.icon(
                              onPressed: _paste,
                              icon: const KurumiIcon(
                                KurumiIcons.paste,
                                size: 16,
                              ),
                              label: Text(strings.paste),
                            )
                          : null,
                    ),
                  ),
                ),
                if (parsed is FavoriteImportInvalid)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      strings.invalid,
                      style: context.kurumiText.bodySmall.copyWith(
                        color: context.kurumiColors.dangerText,
                      ),
                    ),
                  ),
                if (parsed case FavoriteImportFull() || FavoriteImportPlain())
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: Row(
                      spacing: 6,
                      children: [
                        Icon(
                          switch (parsed) {
                            FavoriteImportFull() => KurumiIcons.success.data,
                            _ => KurumiIcons.info.data,
                          },
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        Expanded(
                          child: Text(
                            switch (parsed) {
                              FavoriteImportFull() => strings.from_boorusama,
                              _ => strings.tag_list,
                            },
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.hintColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (parsed.drafts.isNotEmpty) ...[
                  _PreviewHeader(
                    trailing: [
                      context.t.favorite_tags.labels.favorite_count(
                        n: parsed.drafts.length,
                      ),
                      if (parsed.collectionCount > 0)
                        strings.collection_count(n: parsed.collectionCount),
                    ].join(' · '),
                  ),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.only(bottom: 12),
                      itemCount: parsed.drafts.length,
                      itemBuilder: (context, index) {
                        final draft = parsed.drafts[index];
                        return _ImportRow(
                          draft: draft,
                          alreadySaved: _existing.match(draft) != null,
                        );
                      },
                    ),
                  ),
                ] else
                  const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ImportRow extends ConsumerWidget {
  const _ImportRow({required this.draft, required this.alreadySaved});

  final SavedSearchDraft draft;
  final bool alreadySaved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(
      queryLanguageByNameProvider(draft.booruTypeName),
    );
    final theme = Kurumi.themeOf(context);
    final muted = theme.colorScheme.outline;

    return ListTile(
      visualDensity: VisualDensity.compact,
      leading: KurumiIcon(KurumiIcons.tag, size: 18, color: muted),
      minLeadingWidth: 24,
      title: Text(draft.displayTitle(language)),
      subtitle: Text(
        switch (draft.collections) {
          [] => context.t.favorite_tags.unlabelled,
          final collections => collections.join(', '),
        },
        style: TextStyle(color: muted),
      ),
      trailing: alreadySaved
          ? Text(
              context.t.favorite_tags.transfer.already_saved,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            )
          : null,
    );
  }
}

class _PreviewHeader extends StatelessWidget {
  const _PreviewHeader({required this.trailing});

  final String trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.t.favorite_tags.transfer.preview,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            trailing,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}
