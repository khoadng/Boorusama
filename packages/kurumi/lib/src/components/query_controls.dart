import 'package:anchor_ui/anchor_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/icon.dart';
import '../icons/icons.dart';
import 'anchor.dart';

/// Keeps the value controls together when the Add button wraps.
class KurumiQueryControls extends StatelessWidget {
  const KurumiQueryControls({
    required this.children,
    required this.addLabel,
    required this.onAdd,
    super.key,
  });
  final List<Widget> children;
  final String addLabel;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    alignment: WrapAlignment.spaceBetween,
    children: [
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: children,
      ),
      FilledButton(
        onPressed: onAdd,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(addLabel),
      ),
    ],
  );
}

class KurumiQueryStepper extends StatelessWidget {
  const KurumiQueryStepper({
    required this.amount,
    required this.muted,
    required this.fewer,
    required this.more,
    required this.min,
    required this.max,
    required this.onStep,
    this.editor,
    super.key,
  });

  final int amount;
  final bool muted;
  final String fewer;
  final String more;
  final int min;
  final int max;
  final ValueChanged<int> onStep;
  final Widget? editor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Widget button(
      KurumiIconGlyph icon,
      String tooltip,
      int delta,
      bool enabled,
    ) => SizedBox(
      width: 32,
      height: 40,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        iconSize: 18,
        onPressed: enabled ? () => onStep(delta) : null,
        icon: KurumiIcon(icon),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            KurumiIcons.remove,
            fewer,
            -1,
            amount > min,
          ),
          Flexible(
            child:
                editor ??
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 24),
                  child: Text(
                    '$amount',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: muted
                          ? colorScheme.outline
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
          ),
          button(
            KurumiIcons.add,
            more,
            1,
            amount < max,
          ),
        ],
      ),
    );
  }
}

class KurumiQueryDropdown<T> extends StatefulWidget {
  const KurumiQueryDropdown({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String label;
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  State<KurumiQueryDropdown<T>> createState() => _QueryDropdownState<T>();
}

class _QueryDropdownState<T> extends State<KurumiQueryDropdown<T>> {
  final _menu = AnchorController();

  @override
  void dispose() {
    _menu.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(10);

    return KurumiAnchor(
      controller: _menu,
      placement: Placement.bottomStart,
      overlayBuilder: (context) => IntrinsicWidth(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final MapEntry(:key, :value) in widget.options.entries)
                Semantics(
                  inMutuallyExclusiveGroup: true,
                  checked: key == widget.selected,
                  child: InkWell(
                    onTap: () {
                      _menu.hide();
                      if (key != widget.selected) widget.onSelected(key);
                    },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: key == widget.selected
                                ? KurumiIcon(
                                    KurumiIcons.check,
                                    size: 18,
                                    color: colorScheme.primary,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            value,
                            style: TextStyle(
                              fontWeight: key == widget.selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      child: Material(
        color: colorScheme.surfaceContainer,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: _menu.toggle,
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 4, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const KurumiIcon(KurumiIcons.dropdown, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class KurumiQueryPresetRow extends StatelessWidget {
  const KurumiQueryPresetRow({
    required this.label,
    required this.onTap,
    super.key,
    this.caption,
    this.trailing,
    this.selected = false,
  });

  final String label;
  final String? caption;
  final Widget? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(10);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? colorScheme.primary.withValues(alpha: 0.16)
            : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (caption case final caption?)
                    Text(
                      caption,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ?trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
