// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../tags/metatag/routes.dart';
import '../../../../tags/metatag/types.dart';
import '../../../../themes/colors/providers.dart';
import '../../../landing/landing.dart';
import 'add_tag_button.dart';
import 'option_tags_arena.dart';

typedef MetatagPageBuilder = Widget Function(
  BuildContext context,
  Set<String> selected,
  ValueChanged<Metatag> onSelected,
);

class MetatagsSection extends ConsumerStatefulWidget {
  const MetatagsSection({
    required this.onOptionTap,
    required this.pageBuilder,
    required this.userMetatags,
    required this.onUserMetatagDeleted,
    required this.onUserMetatagAdded,
    super.key,
    this.onHelpRequest,
  });

  final ValueChanged<String>? onOptionTap;
  final MetatagPageBuilder pageBuilder;
  final List<String>? userMetatags;
  final void Function()? onHelpRequest;
  final Future<void> Function(String tag) onUserMetatagDeleted;
  final Future<void> Function(Metatag tag) onUserMetatagAdded;

  @override
  ConsumerState<MetatagsSection> createState() => _MetatagsSectionState();
}

class _MetatagsSectionState extends ConsumerState<MetatagsSection> {
  final controller = OptionTagsArenaController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userMetatags = widget.userMetatags;

    return Padding(
      padding: const EdgeInsets.only(
        left: 8,
        right: 8,
        bottom: 10,
      ),
      child: OptionTagsArena(
        controller: controller,
        title: context.t.search.metatags.title,
        section: LandingSection.metatags,
        titleTrailing: widget.onHelpRequest != null
            ? IconButton(
                onPressed: widget.onHelpRequest,
                icon: const FaIcon(
                  FontAwesomeIcons.circleQuestion,
                  size: 18,
                ),
              )
            : const SizedBox.shrink(),
        children: [
          if (userMetatags != null)
            ...userMetatags.map(
              (tag) => ValueListenableBuilder(
                valueListenable: controller.editMode,
                builder: (context, editMode, _) => _buildChip(tag, editMode),
              ),
            ),
          ValueListenableBuilder(
            valueListenable: controller.editMode,
            builder: (context, editMode, _) => _buildAddButton(context),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String tag, bool editMode) {
    final colors = ref
        .watch(booruChipColorsProvider)
        .fromColor(
          Kurumi.themeOf(context).colorScheme.primary,
        );

    return KurumiMaterialRawChip(
      visualDensity: VisualDensity.compact,
      label: Text(tag, style: TextStyle(color: colors?.foregroundColor)),
      backgroundColor: colors?.backgroundColor,
      side: colors != null ? BorderSide(color: colors.borderColor) : null,
      onPressed: editMode ? null : () => widget.onOptionTap?.call(tag),
      deleteIcon: Icon(
        Symbols.close,
        size: 18,
        color: colors?.foregroundColor,
      ),
      onDeleted: editMode ? () => widget.onUserMetatagDeleted(tag) : null,
    );
  }

  Widget _buildAddButton(BuildContext context) {
    return AddTagButton(
      onPressed: () => goToMetatagsPage(
        context,
        builder: (context) => widget.pageBuilder(
          context,
          {...?widget.userMetatags},
          widget.onUserMetatagAdded,
        ),
      ),
    );
  }
}
