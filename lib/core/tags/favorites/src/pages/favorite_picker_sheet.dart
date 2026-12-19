// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import '../../../../cache/providers.dart';
import '../../../../configs/config/providers.dart';
import '../../../../search/options/types.dart';
import '../../../../search/queries/providers.dart';
import '../../../../search/saved/providers.dart';
import '../../../../search/saved/types.dart';
import '../../../../search/search/widgets.dart';
import '../../../../search/syntax/providers.dart';
import '../providers/local_providers.dart';
import '../types/favorite_picker.dart';
import '../types/favorite_search_filter.dart';
import '../widgets/favorite_options.dart';
import '../widgets/unsaved_changes_scope.dart';
import 'create_favorite_list_sheet.dart';

class FavoritePickerSheet extends ConsumerStatefulWidget {
  const FavoritePickerSheet({
    required this.subject,
    required this.searches,
    super.key,
  });

  final FavoritePickerSubject subject;
  final List<SavedSearch> searches;

  @override
  ConsumerState<FavoritePickerSheet> createState() =>
      _FavoritePickerSheetState();
}

class _FavoritePickerSheetState extends ConsumerState<FavoritePickerSheet> {
  String get _initialCollection {
    final fromSearch = widget.subject is FavoritePickerAdd;
    final label = fromSearch
        ? ref.read(miscDataProvider(kSearchSelectedFavoriteTagLabelKey))
        : ref.read(selectedFavoriteTagLabelProvider);
    if (label.isEmpty) return '';
    final searches =
        fromSearch ||
            ref.read(selectedFavoriteSiteFilterProvider) ==
                FavoriteSiteFilter.thisSite
        ? ref.read(savedSearchesOnSiteProvider)
        : widget.searches;
    return searches.any((s) => s.collections.contains(label)) ? label : '';
  }

  late final initial = FavoritePickerState.initial(
    subject: widget.subject,
    searches: widget.searches,
    initialCollection: _initialCollection,
    language: switch (widget.subject) {
      FavoritePickerAdd(:final draft) => ref.read(
        queryLanguageByNameProvider(draft.booruTypeName),
      ),
      FavoritePickerEdit(:final language) => language,
    },
  );
  late var picker = initial;
  late var lists = FavoriteListSummary.fromSearches(widget.searches);
  late final initialName = switch (widget.subject) {
    FavoritePickerAdd(:final draft) => draft.name,
    FavoritePickerEdit(:final search) => search?.name,
  };
  late final nameController = TextEditingController(text: initialName);
  late final initialEverywhere = switch (widget.subject) {
    FavoritePickerEdit(search: final search?) => search.isEverywhere,
    _ => false,
  };
  late var everywhere = initialEverywhere;
  var dropOptions = false;
  RichTextController? queryController;
  String? queryError;

  FavoritePickerEdit? get _edit => switch (widget.subject) {
    final FavoritePickerEdit edit => edit,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    if (_edit case final edit?) {
      final matcher = ref.read(queryMatcherProvider(ref.readConfigAuth));
      queryController = RichTextController(
        text: edit.initialQuery,
        matchers: [?matcher],
      );
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    queryController?.dispose();
    super.dispose();
  }

  void _save() {
    final name = favoriteNameFrom(nameController.text);
    final query = queryController?.text.trim();

    if (_edit case final edit?
        when query == null ||
            query.isEmpty ||
            (query != edit.initialQuery && edit.readQuery(query).isEmpty)) {
      setState(
        () => queryError = context.t.favorite_tags.editor.enter_value,
      );
      return;
    }

    Navigator.of(context).pop(
      FavoritePickerSaved(
        collections: picker.picked,
        name: name,
        query: query,
        dropOptions: dropOptions,
        everywhere: _edit != null ? everywhere : null,
      ),
    );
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
    final edit = _edit;
    final hasChanges =
        picker.picked.length != initial.picked.length ||
        !picker.picked.containsAll(initial.picked) ||
        favoriteNameFrom(nameController.text) != initialName ||
        dropOptions ||
        everywhere != initialEverywhere ||
        (edit != null && queryController?.text != edit.initialQuery);

    final media = MediaQuery.of(context);
    final maxHeight =
        (media.size.height -
            media.viewInsets.bottom -
            media.padding.top -
            kToolbarHeight) *
        0.9;

    final nameField = Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: KurumiTextField(
        controller: nameController,
        maxLength: 255,
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: context.t.favorite_tags.editor.name_hint,
          counterText: '',
        ),
      ),
    );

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
              title: switch (edit) {
                FavoritePickerEdit(search: _?) =>
                  context.t.favorite_tags.editor.edit_title,
                _ => context.t.favorite_tags.save_search,
              },
              closeTooltip: context.t.generic.action.cancel,
              confirmTooltip: context.t.generic.action.save,
              onClose: () => Navigator.of(context).maybePop(),
              onConfirm: (queryController?.text.trim().isEmpty ?? false)
                  ? null
                  : _save,
              dense: true,
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  ...switch (widget.subject) {
                    FavoritePickerAdd(:final draft) => [
                      _DraftPreview(tags: draft.tags),
                      _OptionsText(options: draft.options),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Text(context.t.favorite_tags.show_on),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                draft.siteUrl.isEmpty
                                    ? context.t.favorite_tags.everywhere
                                    : draft.siteUrl,
                                textAlign: TextAlign.end,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _ScopeHint(everywhere: draft.siteUrl.isEmpty),
                      nameField,
                    ],
                    final FavoritePickerEdit edit => [
                      nameField,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                        child: _QueryField(
                          controller: queryController!,
                          example: edit.language.formatForEdit(const [
                            'mountain',
                            'sunset',
                          ]),
                          autofocus: edit.search == null,
                          errorText: queryError,
                          multiline: edit.language.multilineEdit,
                          onChanged: () => setState(() => queryError = null),
                        ),
                      ),
                      if (edit.search case final search? when !dropOptions)
                        _OptionsText(
                          options: search.optionsOn(edit.booruTypeName),
                          onRemove: () => setState(() => dropOptions = true),
                        ),
                      _ShowOnField(
                        site: edit.siteOfSearch,
                        everywhere: everywhere,
                        onChanged: (value) =>
                            setState(() => everywhere = value),
                      ),
                      _ScopeHint(everywhere: everywhere),
                    ],
                  },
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
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        leading: const KurumiIcon(KurumiIcons.search, size: 20),
                        hintText: context.t.favorite_tags.labels.search_hint,
                        onChanged: (value) =>
                            setState(() => picker = picker.withFilter(value)),
                      ),
                    ),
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
    required this.errorText,
    required this.multiline,
    required this.onChanged,
    required this.example,
  });

  final String example;
  final RichTextController controller;
  final bool autofocus;
  final String? errorText;
  final bool multiline;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final hint = context.t.favorite_tags.query_hint;

    return QuickSearchTextField(
      controller: controller,
      autofocus: autofocus,
      textInputAction: multiline
          ? TextInputAction.newline
          : TextInputAction.done,
      keyboardType: multiline ? TextInputType.multiline : null,
      showInputSelector: false,
      layout: QuickSearchTextFieldLayout.composer,
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        hintText: '$hint ($example)',
        hintMaxLines: 2,
        errorText: errorText,
      ),
    );
  }
}

class _OptionsText extends ConsumerWidget {
  const _OptionsText({required this.options, this.onRemove});

  final SearchOptionValues options;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return switch (ref.watchOptionChanges(context, options)) {
      [] => const SizedBox.shrink(),
      final changes => Padding(
        padding: EdgeInsets.fromLTRB(16, 2, onRemove != null ? 4 : 16, 2),
        child: Row(
          spacing: 6,
          children: [
            KurumiIcon(
              KurumiIcons.options,
              size: 14,
              color: colorScheme.hintColor,
            ),
            Expanded(
              child: Text(
                changes.join(' · '),
                style: TextStyle(fontSize: 12, color: colorScheme.hintColor),
              ),
            ),
            if (onRemove case final onRemove?)
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: context.t.favorite_tags.editor.remove_options,
                onPressed: onRemove,
                icon: KurumiIcon(
                  KurumiIcons.close,
                  size: 16,
                  color: colorScheme.hintColor,
                ),
              ),
          ],
        ),
      ),
    };
  }
}

class _ScopeHint extends StatelessWidget {
  const _ScopeHint({required this.everywhere});
  final bool everywhere;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final strings = context.t.favorite_tags;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Text(
        everywhere ? strings.shared_everywhere : strings.shared_site,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ShowOnField extends StatelessWidget {
  const _ShowOnField({
    required this.site,
    required this.everywhere,
    required this.onChanged,
  });

  final String site;
  final bool everywhere;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
      child: Row(
        children: [
          Text(
            context.t.favorite_tags.show_on,
            style: theme.textTheme.bodyMedium,
          ),
          const Spacer(),
          Flexible(
            flex: 3,
            child: KurumiOptionDropDownButton<bool>(
              backgroundColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              value: everywhere,
              items: [
                DropdownMenuItem(
                  value: false,
                  child: Text(site, overflow: TextOverflow.ellipsis),
                ),
                DropdownMenuItem(
                  value: true,
                  child: Text(context.t.favorite_tags.everywhere),
                ),
              ],
              onChanged: (value) {
                if (value != null) onChanged(value);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftPreview extends StatelessWidget {
  const _DraftPreview({required this.tags});

  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        scrollDirection: Axis.horizontal,
        itemCount: tags.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) => _DraftChip(tag: tags[index]),
      ),
    );
  }
}

class _DraftChip extends StatelessWidget {
  const _DraftChip({required this.tag});

  final String tag;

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
        child: Center(
          widthFactor: 1,
          child: Text(
            tag,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurface,
            ),
          ),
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
