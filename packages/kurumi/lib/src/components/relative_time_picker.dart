import 'package:anchor_ui/anchor_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'relative_time.dart';
import 'anchor.dart';
import '../icons/icon.dart';
import '../icons/icons.dart';

/// Phrases for [KurumiRelativeTimePicker]. Defaults are English; the app passes its
/// own translations.
class KurumiRelativeTimeLabels {
  const KurumiRelativeTimeLabels({
    this.directions = const {
      KurumiRelativeTimeDirection.newer: 'Last',
      KurumiRelativeTimeDirection.older: 'Older than',
    },
    this.unit = _unit,
    this.add = 'Add',
    this.pickDates = 'Pick exact dates',
    this.fewer = 'Fewer',
    this.more = 'More',
  });

  final Map<KurumiRelativeTimeDirection, String> directions;

  /// The unit name for [amount], so languages can pick their plural form.
  final String Function(KurumiTimeUnit unit, int amount) unit;
  final String add;
  final String pickDates;
  final String fewer;
  final String more;
}

String _unit(KurumiTimeUnit unit, int amount) =>
    '${unit.name}${amount == 1 ? '' : 's'}';

class KurumiRelativeTimePreset {
  const KurumiRelativeTimePreset({
    required this.label,
    required this.value,
    this.caption,
  });

  final String label;
  final KurumiRelativeTime value;
  final String? caption;
}

/// A row that builds any time relative to now ("Last 3 days"), above one-tap presets.
///
/// Like the date picker it keeps no value of its own: [value] comes from the
/// search text and every change goes back through [onChanged]. With no
/// [value], the row shows [initial] greyed out and reports nothing until it
/// is touched.
class KurumiRelativeTimePicker extends StatelessWidget {
  const KurumiRelativeTimePicker({
    required this.value,
    required this.onChanged,
    required this.onAdd,
    required this.presets,
    required this.onPresetSelected,
    super.key,
    this.onPickDates,
    this.initial = const KurumiRelativeTime(
      KurumiRelativeTimeDirection.newer,
      1,
      KurumiTimeUnit.week,
    ),
    this.labels = const KurumiRelativeTimeLabels(),
  });

  final KurumiRelativeTime? value;
  final ValueChanged<KurumiRelativeTime> onChanged;
  final ValueChanged<KurumiRelativeTime> onAdd;
  final List<KurumiRelativeTimePreset> presets;
  final ValueChanged<KurumiRelativeTime> onPresetSelected;
  final VoidCallback? onPickDates;
  final KurumiRelativeTime initial;
  final KurumiRelativeTimeLabels labels;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final shown = value ?? initial;
    final active = value != null;
    final divider = Divider(height: 17, color: colorScheme.outlineVariant);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _Dropdown(
                  label: labels.directions[shown.direction] ?? '',
                  options: {
                    for (final d in KurumiRelativeTimeDirection.values)
                      d: labels.directions[d] ?? d.name,
                  },
                  selected: shown.direction,
                  onSelected: (d) => onChanged(shown.copyWith(direction: d)),
                ),
                _Stepper(
                  amount: shown.amount,
                  muted: !active,
                  labels: labels,
                  onStep: (delta) => onChanged(shown.step(delta)),
                ),
                _Dropdown(
                  label: labels.unit(shown.unit, shown.amount),
                  options: {
                    for (final u in KurumiTimeUnit.values)
                      u: labels.unit(u, shown.amount),
                  },
                  selected: shown.unit,
                  onSelected: (u) => onChanged(shown.copyWith(unit: u)),
                ),
              ],
            ),
            FilledButton(
              onPressed: switch (value) {
                final v? => () => onAdd(v),
                null => null,
              },
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(labels.add),
            ),
          ],
        ),
        divider,
        for (final preset in presets)
          _PresetRow(
            label: preset.label,
            caption: preset.caption,
            selected: preset.value == value,
            onTap: () => onPresetSelected(preset.value),
          ),
        if (onPickDates case final onPickDates?) ...[
          divider,
          _PresetRow(
            label: labels.pickDates,
            trailing: KurumiIcon(
              KurumiIcons.chevronRight,
              size: 20,
              color: colorScheme.outline,
            ),
            onTap: onPickDates,
          ),
        ],
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.amount,
    required this.muted,
    required this.labels,
    required this.onStep,
  });

  final int amount;
  final bool muted;
  final KurumiRelativeTimeLabels labels;
  final ValueChanged<int> onStep;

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
            labels.fewer,
            -1,
            amount > KurumiRelativeTime.minAmount,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 24),
            child: Text(
              '$amount',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: muted ? colorScheme.outline : colorScheme.onSurface,
              ),
            ),
          ),
          button(
            KurumiIcons.add,
            labels.more,
            1,
            amount < KurumiRelativeTime.maxAmount,
          ),
        ],
      ),
    );
  }
}

class _Dropdown<T> extends StatefulWidget {
  const _Dropdown({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  State<_Dropdown<T>> createState() => _DropdownState<T>();
}

class _DropdownState<T> extends State<_Dropdown<T>> {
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

class _PresetRow extends StatelessWidget {
  const _PresetRow({
    required this.label,
    required this.onTap,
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
                        color: colorScheme.outline,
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
