// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../../configs/config/types.dart';
import '../../../../tags/autocompletes/types.dart';
import '../../../queries/providers.dart';
import '../../../suggestions/suggestions_notifier.dart';
import '../../../suggestions/tag_suggestion_items.dart';
import '../widgets/booru_search_bar.dart';

void showSimpleTagSearchView(
  BuildContext context, {
  required Widget Function(BuildContext context, bool isMobile) builder,
  bool ensureValidTag = false,
  Widget Function(String text)? floatingActionButton,
  RouteSettings? settings,
}) {
  Kurumi.showAppModalBarBottomSheet(
    context: context,
    settings: settings,
    builder: (context) => builder(context, true),
  );
}

class SimpleTagSearchView extends ConsumerStatefulWidget {
  const SimpleTagSearchView({
    required this.onSelected,
    super.key,
    this.ensureValidTag = true,
    this.closeOnSelected = true,
    this.showInputSelector = true,
    this.floatingActionButton,
    this.backButton,
    this.onSubmitted,
    this.textColorBuilder,
    this.emptyBuilder,
    this.initialConfig,
  });

  final BooruConfigAuth? initialConfig;
  final void Function(String tag, bool isRaw) onSelected;
  final bool ensureValidTag;
  final bool closeOnSelected;
  final bool showInputSelector;
  final Widget Function(String currentText)? floatingActionButton;
  final Widget? backButton;
  final void Function(BuildContext context, String text, bool isRaw)?
  onSubmitted;
  final Color? Function(AutocompleteData tag)? textColorBuilder;
  final Widget Function(TextEditingController controller)? emptyBuilder;

  @override
  ConsumerState<SimpleTagSearchView> createState() =>
      _SimpleTagSearchViewState();
}

class _SimpleTagSearchViewState extends ConsumerState<SimpleTagSearchView> {
  final textEditingController = TextEditingController();
  final focus = FocusNode();

  @override
  void dispose() {
    textEditingController.dispose();
    focus.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final config = widget.initialConfig ?? ref.watchConfigAuth;
    final suggestionNotifier = ref.watch(
      suggestionsNotifierProvider(config).notifier,
    );

    final selectedInputType = ref.watch(selectedInputTypeSelectorProvider);
    final inputType = widget.showInputSelector
        ? selectedInputType
        : InputType.single;
    final isRaw = inputType == InputType.raw;
    final language = ref.watch(queryLanguageProvider(config));

    return ValueListenableBuilder(
      valueListenable: textEditingController,
      builder: (context, query, child) {
        final target = language.completion(query.text, multiToken: isRaw);
        final suggestionTags = ref.watch(
          suggestionProvider((config, '${target.prefix}${target.term}')),
        );
        final tags = widget.ensureValidTag
            ? suggestionTags.where((e) => e.category != null).toIList()
            : suggestionTags;

        return Scaffold(
          floatingActionButton: widget.floatingActionButton?.call(target.term),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: BooruSearchBar(
                        focus: focus,
                        controller: textEditingController,
                        leading: widget.backButton,
                        trailing: isRaw
                            ? Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: query.text.isEmpty
                                    ? const _AddButton(
                                        onTap: null,
                                      )
                                    : _AddButton(
                                        onTap: () {
                                          widget.onSelected(
                                            query.text.trimRight(),
                                            isRaw,
                                          );
                                          if (widget.closeOnSelected) {
                                            Navigator.of(context).pop();
                                          }
                                        },
                                      ),
                              )
                            : null,
                        autofocus: true,
                        onSubmitted: (text) =>
                            widget.onSubmitted?.call(context, text, isRaw),
                        onChanged: (value) {
                          final target = language.completion(
                            value,
                            multiToken: isRaw,
                          );
                          if (target.term.isNotEmpty) {
                            suggestionNotifier.getSuggestions(
                              '${target.prefix}${target.term}',
                            );
                          }
                        },
                      ),
                    ),
                    if (widget.showInputSelector) const InputSelectorButton(),
                  ],
                ),
              ),
              if (tags.isNotEmpty)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: TagSuggestionItems(
                      config: config,
                      backgroundColor: colorScheme.surface,
                      tags: tags,
                      padding: EdgeInsets.zero,
                      onItemTap: (tag) {
                        if (isRaw) {
                          final next =
                              '${target.before}${target.prefix}${tag.value}${target.suffix}';
                          textEditingController
                            ..text = next
                            ..selection = TextSelection.collapsed(
                              offset: next.length,
                            );
                          focus.requestFocus();
                          suggestionNotifier.clear();
                        } else {
                          if (widget.closeOnSelected) {
                            Navigator.of(context).pop();
                          }
                          widget.onSelected(tag.value, isRaw);
                        }
                      },
                      currentQuery: isRaw ? target.term : query.text,
                    ),
                  ),
                )
              else
                Expanded(
                  child: widget.emptyBuilder != null
                      ? SingleChildScrollView(
                          child: widget.emptyBuilder!(textEditingController),
                        )
                      : const Center(
                          child: SizedBox.shrink(),
                        ),
                ),
            ],
          ),
        );
      },
    );
  }
}

final selectedInputTypeSelectorProvider = StateProvider<InputType>(
  (ref) => InputType.single,
);

enum InputType {
  single,
  raw,
}

class InputSelectorButton extends ConsumerWidget {
  const InputSelectorButton({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return KurumiOptionDropDownButton(
      alignment: AlignmentDirectional.centerStart,
      value: ref.watch(selectedInputTypeSelectorProvider),
      onChanged: (value) =>
          ref.read(selectedInputTypeSelectorProvider.notifier).state =
              value ?? InputType.single,
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 12,
      ),
      items: InputType.values
          .map(
            (value) => DropdownMenuItem(
              value: value,
              child: Text(value.name),
            ),
          )
          .toList(),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.onTap,
  });

  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return Semantics(
      button: true,
      child: Material(
        color: onTap == null
            ? colorScheme.onSurface.withValues(alpha: 0.1)
            : colorScheme.primary,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.all(4),
            child: KurumiIcon(
              KurumiIcons.add,
              color: colorScheme.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
