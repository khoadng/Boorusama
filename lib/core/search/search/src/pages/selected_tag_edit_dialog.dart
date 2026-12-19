// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:rich_text_controller/rich_text_controller.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../../tags/metatag/providers.dart';
import '../../../../tags/metatag/types.dart';
import '../../../../tags/metatag/widgets.dart';
import '../../../queries/providers.dart';
import '../../../suggestions/suggestions_notifier.dart';
import '../../../suggestions/tag_suggestion_items.dart';
import '../../../syntax/providers.dart';

class SelectedTagEditDialog extends ConsumerStatefulWidget {
  const SelectedTagEditDialog({
    required this.initialText,
    required this.onUpdated,
    this.adding = false,
    super.key,
  });

  final String initialText;
  final bool adding;
  final void Function(String tag)? onUpdated;

  @override
  ConsumerState<SelectedTagEditDialog> createState() =>
      _SelectedTagEditDialogState();
}

class _SelectedTagEditDialogState extends ConsumerState<SelectedTagEditDialog> {
  late final RichTextController controller;
  final showSuggestions = ValueNotifier(false);
  final focusNode = FocusNode();
  final suggestionsListbox = KurumiListboxController();

  @override
  void initState() {
    super.initState();

    final matcher = ref.read(queryMatcherProvider(ref.readConfigAuth));

    controller = RichTextController(
      text: widget.initialText,
      matchers: matcher != null ? [matcher] : [],
    );
  }

  @override
  void dispose() {
    showSuggestions.dispose();
    controller.dispose();
    focusNode.dispose();
    suggestionsListbox.dispose();

    super.dispose();
  }

  void _submit(BuildContext context) {
    Navigator.of(context).pop();

    widget.onUpdated?.call(controller.text.trim());
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: _buildEditor(context),
    ),
  );

  Widget _buildEditor(BuildContext context) {
    final config = ref.watchConfigAuth;
    final catalog = ref.watch(metatagCatalogProvider(config));
    final language = ref.watch(queryLanguageProvider(config));
    MetatagNumberInput? scoreOf(String text) {
      final target = language.completion(text, multiToken: true);
      final value = catalog?.readValue(target.term);
      return value is MetatagNumberInput ? value : null;
    }

    return Column(
      children: [
        Material(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: KurumiListboxKeys(
              controller: suggestionsListbox,
              child: KurumiTextField(
                focusNode: focusNode,
                autocorrect: false,
                autofocus: true,
                controller: controller,
                onSubmitted: (text) {
                  final score = scoreOf(text);
                  if (score == null || int.tryParse(score.number) != null) {
                    _submit(context);
                  }
                },
                onChanged: (value) {
                  suggestionsListbox.clear();
                  final target = language.completion(value, multiToken: true);
                  if (target.term.isEmpty) return;

                  if (catalog?.readValue(target.term) is MetatagNumberInput) {
                    return;
                  }
                  showSuggestions.value = true;

                  ref
                      .read(
                        suggestionsNotifierProvider(config).notifier,
                      )
                      .getSuggestions('${target.prefix}${target.term}');
                },
                decoration: InputDecoration(
                  suffixIcon: ValueListenableBuilder(
                    valueListenable: controller,
                    builder: (_, query, _) => scoreOf(query.text) != null
                        ? IconButton(
                            tooltip: context.t.generic.action.cancel,
                            icon: const KurumiIcon(KurumiIcons.close),
                            onPressed: () => Navigator.of(context).pop(),
                          )
                        : TextButton(
                            child: Text(context.t.generic.action.ok),
                            onPressed: () => _submit(context),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (_, query, _) {
            final target = language.completion(query.text, multiToken: true);
            if (target.term.isEmpty) return const SizedBox.shrink();

            if (catalog?.readValue(target.term)
                case final MetatagNumberInput input) {
              void update(String token) {
                final next = '${target.before}${target.prefix}$token';
                controller.value = TextEditingValue(
                  text: next,
                  selection: TextSelection.collapsed(
                    offset: next.length,
                  ),
                );
              }

              return Flexible(
                child: SingleChildScrollView(
                  child: Material(
                    color: Colors.transparent,
                    child: MetatagValuePanel(
                      input: input,
                      commitLabel: widget.adding
                          ? null
                          : context.t.generic.action.save,
                      onChanged: update,
                      onCommitted: (token) {
                        update(token);
                        _submit(context);
                      },
                    ),
                  ),
                ),
              );
            }

            final tags = ref.watch(
              suggestionProvider((config, '${target.prefix}${target.term}')),
            );

            if (tags.isEmpty) return const SizedBox.shrink();

            return ValueListenableBuilder(
              valueListenable: showSuggestions,
              builder: (_, show, _) {
                if (!show) return const SizedBox.shrink();

                return Flexible(
                  child: TagSuggestionItems(
                    config: config,
                    tags: tags,
                    listbox: suggestionsListbox,
                    onItemTap: (tag) {
                      final next =
                          '${target.before}${target.prefix}${tag.value}${target.suffix}';
                      controller
                        ..text = next
                        ..selection = TextSelection.collapsed(
                          offset: next.length,
                        );
                      showSuggestions.value = false;

                      focusNode.requestFocus();
                    },
                    currentQuery: target.term,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(8),
                      bottomRight: Radius.circular(8),
                    ),
                    elevation: 0,
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
