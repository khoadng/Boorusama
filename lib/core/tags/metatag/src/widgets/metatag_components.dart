// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../types/metatag.dart';
import '../types/metatag_picker.dart';

class MetatagFilterChips extends StatelessWidget {
  const MetatagFilterChips({
    required this.picker,
    required this.onChanged,
    super.key,
  });

  final MetatagPickerState picker;
  final ValueChanged<MetatagFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final filters = picker.filters;

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final selected = picker.filter == filter;
          final selectedForeground =
              switch (ThemeData.estimateBrightnessForColor(
                colorScheme.primary,
              )) {
                Brightness.dark => Colors.white,
                Brightness.light => Colors.black,
              };

          return KurumiMaterialChoiceChip(
            showCheckmark: false,
            visualDensity: VisualDensity.compact,
            selected: selected,
            color: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? colorScheme.primary
                  : Colors.transparent,
            ),
            side: BorderSide(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
            ),
            label: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: metatagFilterLabel(context, filter),
                    style: TextStyle(
                      color: selected
                          ? selectedForeground
                          : colorScheme.onSurface,
                      fontWeight: selected ? FontWeight.w600 : null,
                    ),
                  ),
                  TextSpan(
                    text: '  ${picker.countFor(filter)}',
                    style: TextStyle(
                      color: selected
                          ? selectedForeground
                          : colorScheme.hintColor,
                    ),
                  ),
                ],
              ),
            ),
            onSelected: (_) => onChanged(filter),
          );
        },
      ),
    );
  }
}

class MetatagFreeNotice extends StatelessWidget {
  const MetatagFreeNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        spacing: 8,
        children: [
          Icon(Symbols.info, size: 16, color: colorScheme.primary),
          Expanded(
            child: Text(
              context.t.search.metatags_notice,
              style: TextStyle(fontSize: 13, color: colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class MetatagSectionList extends StatelessWidget {
  const MetatagSectionList({
    required this.picker,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final MetatagPickerState picker;
  final Set<String> selected;
  final ValueChanged<Metatag> onSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return switch (picker.sections) {
      [] => Center(
        child: Text(
          context.t.search.metatags.empty,
          style: TextStyle(color: colorScheme.hintColor),
        ),
      ),
      final sections => ListView(
        padding: EdgeInsets.only(
          top: 4,
          bottom: MediaQuery.paddingOf(context).bottom + 12,
        ),
        children: [
          for (final section in sections) ...[
            if (section.group case final group?)
              MetatagSectionHeader(
                label: metatagGroupLabel(context, group),
              ),
            for (final hit in section.hits)
              MetatagTile(
                hit: hit,
                queryLength: picker.normalizedQuery.length,
                showFreeBadge: picker.filter is! FreeMetatags,
                selected: hit.tag.names.any(selected.contains),
                onTap: () => onSelected(hit.tag),
              ),
          ],
        ],
      ),
    };
  }
}

class MetatagSectionHeader extends StatelessWidget {
  const MetatagSectionHeader({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: theme.colorScheme.hintColor,
        ),
      ),
    );
  }
}

class MetatagTile extends StatelessWidget {
  const MetatagTile({
    required this.hit,
    required this.queryLength,
    required this.showFreeBadge,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final MetatagHit hit;
  final int queryLength;
  final bool showFreeBadge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final colorScheme = theme.colorScheme;
    final tag = hit.tag;
    final muted = colorScheme.hintColor;
    final mono = TextStyle(
      fontFamily: 'monospace',
      fontSize: 12,
      color: muted,
    );

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Flexible(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                ..._nameSpans(colorScheme),
                                TextSpan(
                                  text: ':',
                                  style: TextStyle(color: muted),
                                ),
                              ],
                            ),
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (tag.aliases.isNotEmpty)
                          Flexible(
                            child: Text(
                              'or ${tag.aliases.join(', ')}',
                              style: mono,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        if (showFreeBadge && tag.isFree) const _FreeBadge(),
                      ],
                    ),
                    if (tag.description.isNotEmpty)
                      Text(
                        tag.description,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: muted,
                        ),
                      ),
                    if (tag.example.isNotEmpty)
                      Text(
                        tag.example,
                        style: mono,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  Symbols.check,
                  size: 20,
                  color: colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<TextSpan> _nameSpans(ColorScheme colorScheme) {
    final name = hit.tag.name;

    return switch (hit.nameMatchStart) {
      final start? when queryLength > 0 => [
        TextSpan(
          text: name.substring(0, start),
          style: TextStyle(
            color: colorScheme.onSurface.withValues(alpha: 0.6),
            fontWeight: FontWeight.w500,
          ),
        ),
        TextSpan(
          text: name.substring(start, start + queryLength),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        TextSpan(
          text: name.substring(start + queryLength),
          style: TextStyle(
            color: colorScheme.onSurface.withValues(alpha: 0.6),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
      _ => [TextSpan(text: name)],
    };
  }
}

class _FreeBadge extends StatelessWidget {
  const _FreeBadge();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colorScheme.primary.withValues(alpha: 0.18),
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        child: Text(
          context.t.search.metatags.free,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

String metatagFilterLabel(BuildContext context, MetatagFilter filter) =>
    switch (filter) {
      AllMetatags() => context.t.search.metatags.all,
      FreeMetatags() => context.t.search.metatags.free,
      GroupMetatags(:final group) => metatagGroupLabel(context, group),
    };

String metatagGroupLabel(BuildContext context, MetatagGroup group) {
  final groups = context.t.search.metatags.groups;

  return switch (group) {
    MetatagGroup.filter => groups.filter,
    MetatagGroup.people => groups.people,
    MetatagGroup.collection => groups.collection,
    MetatagGroup.count => groups.count,
    MetatagGroup.result => groups.result,
  };
}
