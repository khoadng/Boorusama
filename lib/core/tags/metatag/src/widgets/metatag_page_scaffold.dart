// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../search/search/widgets.dart';

class MetatagPageScaffold extends StatelessWidget {
  const MetatagPageScaffold({
    required this.onQueryChanged,
    required this.body,
    super.key,
    this.onHelp,
    this.filters,
    this.notice,
  });

  final ValueChanged<String> onQueryChanged;
  final Widget body;
  final VoidCallback? onHelp;
  final Widget? filters;
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(onHelp: onHelp),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: BooruSearchBar(
              dense: true,
              backgroundColor: colorScheme.surfaceContainerHighest,
              leading: const Icon(Symbols.search, size: 20),
              hintText: context.t.search.metatags.search_hint,
              onChanged: onQueryChanged,
            ),
          ),
          ?filters,
          ?notice,
          Divider(height: 1, color: colorScheme.outlineVariant),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onHelp});

  final VoidCallback? onHelp;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Row(
        children: [
          _HeaderButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            icon: Symbols.close,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Text(
              context.t.search.metatags.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          switch (onHelp) {
            final help? => _HeaderButton(
              tooltip: context.t.search.metatags.cheatsheet,
              icon: Symbols.help,
              onPressed: help,
            ),
            null => const SizedBox.square(dimension: 40),
          },
        ],
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return IconButton(
      tooltip: tooltip,
      iconSize: 22,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(40),
        shape: const CircleBorder(),
        foregroundColor: colorScheme.onSurface,
        backgroundColor: colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.55,
        ),
      ),
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}
