// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../types/metatag.dart';
import '../types/metatag_value.dart';

/// A picker that stands in for the value of the metatag being typed. Every
/// change goes back as the whole token through [onChanged], so the search
/// text stays the only state; [onCommitted] adds the token as a tag.
class MetatagValuePanel extends StatelessWidget {
  const MetatagValuePanel({
    required this.input,
    required this.onChanged,
    required this.onCommitted,
    super.key,
    this.dateMetatag,
  });

  final MetatagValueInput input;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onCommitted;

  /// Offered from a relative time as a way to pick exact dates instead.
  final Metatag? dateMetatag;

  @override
  Widget build(BuildContext context) => switch (input) {
    final MetatagDateInput input => KurumiQueryPanel(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
      child: KurumiDateQueryPicker(
        value: input.value,
        leading: KurumiQueryName(input.tag.name),
        labels: _dateLabels(context),
        units: input.format.units,
        allowRange: input.format.allowRange,
        allowBeforeAfter: input.format.allowBeforeAfter,
        onAdd: (value) => onCommitted(input.write(value)),
        onChanged: (value) => onChanged(input.write(value)),
      ),
    ),
    final MetatagRelativeTimeInput input => KurumiQueryPanel(
      header: KurumiQueryHeader(
        name: input.tag.name,
        text: input.tag.description,
      ),
      child: KurumiRelativeTimePicker(
        value: input.value,
        labels: _relativeTimeLabels(context),
        presets: [
          for (final (label, value) in _presets(context))
            KurumiRelativeTimePreset(
              label: label,
              value: value,
              caption: input.write(value),
            ),
        ],
        onChanged: (value) => onChanged(input.write(value)),
        onAdd: (value) => onCommitted(input.write(value)),
        onPresetSelected: (value) => onCommitted(input.write(value)),
        onPickDates: switch (dateMetatag) {
          final tag? => () => onChanged('${tag.name}:'),
          null => null,
        },
      ),
    ),
  };
}

KurumiDateQueryLabels _dateLabels(BuildContext context) {
  final values = context.t.search.metatags.values;
  final t = values.date;

  return KurumiDateQueryLabels(
    units: {
      KurumiDateUnit.day: t.units.day,
      KurumiDateUnit.month: t.units.month,
      KurumiDateUnit.year: t.units.year,
    },
    onDay: (date) => t.on_day(date: date),
    inPeriod: (period) => t.in_period(period: period),
    before: (date) => t.before(date: date),
    after: (date) => t.after(date: date),
    range: (start, end) => t.range(start: start, end: end),
    add: values.add,
    hint: (unit, allowRange) => switch ((unit, allowRange)) {
      (KurumiDateUnit.day, true) => t.hint.day,
      (KurumiDateUnit.month, true) => t.hint.month,
      (KurumiDateUnit.year, true) => t.hint.year,
      (KurumiDateUnit.day, false) => t.hint_single.day,
      (KurumiDateUnit.month, false) => t.hint_single.month,
      (KurumiDateUnit.year, false) => t.hint_single.year,
    },
  );
}

KurumiRelativeTimeLabels _relativeTimeLabels(BuildContext context) {
  final t = context.t.search.metatags.values.relative_time;

  return KurumiRelativeTimeLabels(
    directions: {
      KurumiRelativeTimeDirection.newer: t.newer,
      KurumiRelativeTimeDirection.older: t.older,
    },
    unit: (unit, n) => switch (unit) {
      KurumiTimeUnit.hour => t.units.hour(n: n),
      KurumiTimeUnit.day => t.units.day(n: n),
      KurumiTimeUnit.week => t.units.week(n: n),
      KurumiTimeUnit.month => t.units.month(n: n),
      KurumiTimeUnit.year => t.units.year(n: n),
    },
    add: context.t.search.metatags.values.add,
    pickDates: t.pick_dates,
    fewer: t.fewer,
    more: t.more,
  );
}

List<(String, KurumiRelativeTime)> _presets(BuildContext context) {
  final t = context.t.search.metatags.values.relative_time.presets;
  const newer = KurumiRelativeTimeDirection.newer;

  return [
    (t.last_day, const KurumiRelativeTime(newer, 1, KurumiTimeUnit.day)),
    (t.last_week, const KurumiRelativeTime(newer, 1, KurumiTimeUnit.week)),
    (t.last_month, const KurumiRelativeTime(newer, 1, KurumiTimeUnit.month)),
    (t.last_year, const KurumiRelativeTime(newer, 1, KurumiTimeUnit.year)),
    (
      t.older_than_year,
      const KurumiRelativeTime(
        KurumiRelativeTimeDirection.older,
        1,
        KurumiTimeUnit.year,
      ),
    ),
  ];
}
