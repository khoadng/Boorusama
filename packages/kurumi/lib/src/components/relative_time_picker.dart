import 'package:material_ui/material_ui.dart';

import 'relative_time.dart';
import 'query_controls.dart';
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
        KurumiQueryControls(
          addLabel: labels.add,
          onAdd: switch (value) {
            final v? => () => onAdd(v),
            null => null,
          },
          children: [
            KurumiQueryDropdown(
              label: labels.directions[shown.direction] ?? '',
              options: {
                for (final d in KurumiRelativeTimeDirection.values)
                  d: labels.directions[d] ?? d.name,
              },
              selected: shown.direction,
              onSelected: (d) => onChanged(shown.copyWith(direction: d)),
            ),
            KurumiQueryStepper(
              amount: shown.amount,
              muted: !active,
              fewer: labels.fewer,
              more: labels.more,
              min: KurumiRelativeTime.minAmount,
              max: KurumiRelativeTime.maxAmount,
              onStep: (delta) => onChanged(shown.step(delta)),
            ),
            KurumiQueryDropdown(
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
        divider,
        for (final preset in presets)
          KurumiQueryPresetRow(
            label: preset.label,
            caption: preset.caption,
            selected: preset.value == value,
            onTap: () => onPresetSelected(preset.value),
          ),
        if (onPickDates case final onPickDates?) ...[
          divider,
          KurumiQueryPresetRow(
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
