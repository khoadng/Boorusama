// Flutter imports:
import 'package:flutter/services.dart';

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
    this.commitLabel,
  });

  final MetatagValueInput input;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onCommitted;

  /// Offered from a relative time as a way to pick exact dates instead.
  final Metatag? dateMetatag;
  final String? commitLabel;

  @override
  Widget build(BuildContext context) => switch (input) {
    final MetatagNumberInput input => _scorePanel(context, input),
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

  Widget _scorePanel(BuildContext context, MetatagNumberInput input) {
    final values = context.t.search.metatags.values;
    final t = values.score;
    final comparisons = {
      '>=': t.at_least,
      '>': t.more_than,
      '': t.exactly,
      '<=': t.at_most,
      '<': t.less_than,
    };
    final op = input.comparator;
    final label = comparisons[op]!;
    final amount = int.tryParse(input.number);
    final shown = amount ?? (input.number == '-' ? 0 : 10);
    String token(int n) => '${input.name}:$op$n';

    return KurumiQueryPanel(
      header: KurumiQueryHeader(name: input.name, text: t.hint),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          KurumiQueryControls(
            addLabel: commitLabel ?? values.add,
            onAdd: amount == null ? null : () => onCommitted(token(amount)),
            children: [
              KurumiQueryDropdown(
                label: label,
                selected: op,
                options: comparisons,
                onSelected: (next) {
                  final number = input.number.isEmpty ? '$shown' : input.number;
                  onChanged('${input.name}:$next$number');
                },
              ),
              KurumiQueryStepper(
                amount: shown,
                editor: _ScoreField(
                  number: input.number,
                  onChanged: (text) => onChanged('${input.name}:$op$text'),
                  onSubmitted: (value) => onCommitted(token(value)),
                ),
                muted: amount == null,
                min: -2147483648,
                max: 2147483647,
                fewer: values.relative_time.fewer,
                more: values.relative_time.more,
                onStep: (delta) => onChanged(token(shown + delta)),
              ),
            ],
          ),
          Divider(
            height: 17,
            color: Kurumi.themeOf(context).colorScheme.outlineVariant,
          ),
          for (final n in [10, 50, 100])
            KurumiQueryPresetRow(
              label: t.preset(comparison: label, amount: n),
              caption: token(n),
              selected: amount == n,
              onTap: () => onCommitted(token(n)),
            ),
        ],
      ),
    );
  }
}

class _ScoreField extends StatefulWidget {
  const _ScoreField({
    required this.number,
    required this.onChanged,
    required this.onSubmitted,
  });
  final String number;
  final ValueChanged<String> onChanged;
  final ValueChanged<int> onSubmitted;

  @override
  State<_ScoreField> createState() => _ScoreFieldState();
}

class _ScoreFieldState extends State<_ScoreField> {
  late final _controller = TextEditingController(text: widget.number);
  static final _integer = RegExp(r'^-?[0-9]*$');

  @override
  void didUpdateWidget(_ScoreField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.number) {
      _controller.value = TextEditingValue(
        text: widget.number,
        selection: TextSelection.collapsed(offset: widget.number.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Kurumi.themeOf(context).colorScheme;
    return SizedBox(
      width: 54,
      height: 40,
      child: TextField(
        controller: _controller,
        keyboardType: const TextInputType.numberWithOptions(signed: true),
        textInputAction: TextInputAction.done,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        decoration: InputDecoration(
          hintText: '10',
          hintStyle: TextStyle(color: colors.outline),
          isDense: true,
          filled: true,
          fillColor: colors.surfaceContainerHigh,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 9,
            horizontal: 2,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: colors.primary),
          ),
        ),
        inputFormatters: [
          TextInputFormatter.withFunction(
            (old, next) => _integer.hasMatch(next.text) ? next : old,
          ),
        ],
        onTap: () => _controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _controller.text.length,
        ),
        onChanged: widget.onChanged,
        onSubmitted: (text) {
          if (int.tryParse(text) case final value?) widget.onSubmitted(value);
        },
      ),
    );
  }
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
