// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../../search/search/widgets.dart';
import '../../../../search/syntax/providers.dart';
import '../types/favorite_picker.dart';
import '../types/favorite_tag.dart';
import '../widgets/unsaved_changes_scope.dart';
import 'create_favorite_list_sheet.dart';

class FavoritePickerSheet extends ConsumerStatefulWidget {
  const FavoritePickerSheet({
    required this.drafts,
    required this.favorites,
    super.key,
    this.editableQuery = false,
  });

  final List<FavoriteDraft> drafts;
  final List<FavoriteTag> favorites;
  final bool editableQuery;

  @override
  ConsumerState<FavoritePickerSheet> createState() =>
      _FavoritePickerSheetState();
}

class _FavoritePickerSheetState extends ConsumerState<FavoritePickerSheet> {
  late final initial = FavoritePickerState.initial(
    drafts: widget.drafts,
    favorites: widget.favorites,
  );
  late var picker = initial;
  late var lists = FavoriteListSummary.fromFavorites(widget.favorites);
  late final initialRaw = widget.drafts.firstOrNull?.isRaw ?? false;
  late var isRaw = initialRaw;
  late final RichTextController queryController;
  String? queryError;

  @override
  void initState() {
    super.initState();
    final matcher = ref.read(queryMatcherProvider(ref.readConfigAuth));
    queryController = RichTextController(
      text: widget.drafts.firstOrNull?.name ?? '',
      matchers: [?matcher],
    );
  }

  @override
  void dispose() {
    queryController.dispose();
    super.dispose();
  }

  void _save() {
    if (!widget.editableQuery) {
      Navigator.of(context).pop(FavoritePickerSaved(picker.picked));
      return;
    }

    switch (FavoriteDraft.fromInput(queryController.text, isRaw: isRaw)) {
      case null:
        setState(
          () => queryError = context.t.favorite_tags.editor.enter_value,
        );
      case final draft:
        Navigator.of(
          context,
        ).pop(FavoritePickerSaved(picker.picked, draft: draft));
    }
  }

  Future<void> _createList() async {
    final name = await showCreateFavoriteListSheet(context);
    if (name == null || !mounted) return;

    setState(() {
      if (!lists.any((e) => e.name == name)) {
        lists = [
          FavoriteListSummary(name: name, count: 0, lastUsed: DateTime.now()),
          ...lists,
        ];
      }
      picker = picker.check(name);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final strings = context.t.favorite_tags.picker;
    final hasChanges =
        picker.picked.length != initial.picked.length ||
        !picker.picked.containsAll(initial.picked) ||
        (widget.editableQuery &&
            (queryController.text != (widget.drafts.firstOrNull?.name ?? '') ||
                isRaw != initialRaw));

    final media = MediaQuery.of(context);
    final maxHeight =
        (media.size.height -
            media.viewInsets.bottom -
            media.padding.top -
            kToolbarHeight) *
        0.9;

    return UnsavedChangesScope(
      hasChanges: hasChanges,
      onSave: _save,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KurumiBottomSheetHeader(
              title: switch (widget.drafts.length) {
                1 when widget.editableQuery && picker.isEditing =>
                  context.t.favorite_tags.editor.edit_title,
                final n when n > 1 => strings.title_bulk(n: n),
                _ => strings.title,
              },
              closeTooltip: context.t.generic.action.cancel,
              confirmTooltip: context.t.generic.action.save,
              onClose: () => Navigator.of(context).maybePop(),
              onConfirm: _save,
              dense: true,
            ),
            if (widget.editableQuery)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: _QueryField(
                  controller: queryController,
                  autofocus: widget.drafts.isEmpty,
                  isRaw: isRaw,
                  errorText: queryError,
                  onRawChanged: (value) => setState(() {
                    isRaw = value;
                    queryError = null;
                  }),
                  onChanged: () => setState(() => queryError = null),
                ),
              )
            else
              _DraftPreview(drafts: widget.drafts),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  Text(
                    strings.save_to.toUpperCase(),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Tooltip(
                    message: strings.lists_info,
                    triggerMode: TooltipTriggerMode.tap,
                    showDuration: const Duration(seconds: 5),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: KurumiIcon(
                        KurumiIcons.info,
                        size: 16,
                        color: theme.colorScheme.hintColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (lists.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                child: BooruSearchBar(
                  dense: true,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  leading: const KurumiIcon(KurumiIcons.search, size: 20),
                  hintText: context.t.favorite_tags.labels.search_hint,
                  onChanged: (value) =>
                      setState(() => picker = picker.withFilter(value)),
                ),
              ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  ListTile(
                    visualDensity: VisualDensity.compact,
                    leading: SizedBox(
                      width: _kLeadingWidth,
                      child: KurumiIcon(
                        KurumiIcons.add,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      strings.new_list,
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onTap: _createList,
                  ),
                  for (final list in picker.visibleLists(lists))
                    _ListRow(
                      list: list,
                      checked: picker.picked.contains(list.name),
                      onTap: () =>
                          setState(() => picker = picker.toggle(list.name)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueryField extends StatelessWidget {
  const _QueryField({
    required this.controller,
    required this.autofocus,
    required this.isRaw,
    required this.errorText,
    required this.onRawChanged,
    required this.onChanged,
  });

  final RichTextController controller;
  final bool autofocus;
  final bool isRaw;
  final String? errorText;
  final ValueChanged<bool> onRawChanged;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final tagLabel = context.t.favorite_tags.editor.tag;
    final rawLabel = context.t.search.raw_query;

    return QuickSearchTextField(
      controller: controller,
      autofocus: autofocus,
      maxLength: 255,
      textInputAction: TextInputAction.done,
      showInputSelector: false,
      layout: QuickSearchTextFieldLayout.composer,
      quickSearchInsertMode: isRaw
          ? QuickSearchInsertMode.insertAtCursor
          : QuickSearchInsertMode.replace,
      composerTrailing: KurumiOptionDropDownButton<bool>(
        backgroundColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        value: isRaw,
        items: [
          DropdownMenuItem(value: false, child: Text(tagLabel)),
          DropdownMenuItem(value: true, child: Text(rawLabel)),
        ],
        onChanged: (value) {
          if (value != null) onRawChanged(value);
        },
      ),
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        hintText: isRaw ? rawLabel : tagLabel,
        errorText: errorText,
        counterText: '',
      ),
    );
  }
}

class _DraftPreview extends StatelessWidget {
  const _DraftPreview({required this.drafts});

  final List<FavoriteDraft> drafts;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        scrollDirection: Axis.horizontal,
        itemCount: drafts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) => _DraftChip(draft: drafts[index]),
      ),
    );
  }
}

class _DraftChip extends StatelessWidget {
  const _DraftChip({required this.draft});

  final FavoriteDraft draft;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final colorScheme = theme.colorScheme;

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colorScheme.surfaceContainerHighest,
        shape: StadiumBorder(
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            if (draft.isRaw)
              KurumiIcon(
                KurumiIcons.code,
                size: 16,
                color: colorScheme.outline,
              ),
            Text(
              draft.name,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListRow extends StatelessWidget {
  const _ListRow({
    required this.list,
    required this.checked,
    required this.onTap,
  });

  final FavoriteListSummary list;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final muted = theme.colorScheme.outline;

    return ListTile(
      visualDensity: VisualDensity.compact,
      leading: SizedBox(
        width: _kLeadingWidth,
        child: Checkbox(
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          value: checked,
          onChanged: (_) => onTap(),
        ),
      ),
      title: Text(list.name),
      subtitle: Text(
        list.lastUsed.fuzzify(locale: Localizations.localeOf(context)),
        style: TextStyle(color: muted),
      ),
      trailing: Text(
        context.t.favorite_tags.labels.favorite_count(n: list.count),
        style: theme.textTheme.bodyMedium?.copyWith(color: muted),
      ),
      onTap: onTap,
    );
  }
}

const _kLeadingWidth = 40.0;
