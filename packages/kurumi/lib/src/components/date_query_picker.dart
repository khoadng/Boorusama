import 'package:anchor_ui/anchor_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/extensions.dart';

import 'anchor.dart';
import 'date_query.dart';
import 'date_query_format.dart';
import 'date_query_labels.dart';
import 'segmented_button.dart';
import '../icons/icon.dart';
import '../icons/icons.dart';

/// A calendar that edits a [KurumiDateQuery]. It holds no selection of its
/// own: every tap reports a whole new value through [onChanged], and a new
/// [value] from outside (for example, the user editing text) moves the view
/// to it. Swiping only changes which month or year is shown.
class KurumiDateQueryPicker extends StatefulWidget {
  const KurumiDateQueryPicker({
    required this.value,
    required this.onChanged,
    super.key,
    this.leading,
    this.labels = const KurumiDateQueryLabels(),
    this.initialUnit = KurumiDateUnit.day,
    this.units = KurumiDateUnit.values,
    this.allowRange = true,
    this.allowBeforeAfter = true,
    this.onAdd,
    this.firstDate,
    this.today,
  });

  final KurumiDateQuery? value;
  final ValueChanged<KurumiDateQuery> onChanged;
  final Widget? leading;
  final KurumiDateQueryLabels labels;
  final KurumiDateUnit initialUnit;

  /// The views offered in the footer; the switch hides with only one.
  final List<KurumiDateUnit> units;
  final bool allowRange;

  /// Offers Before and After from the read-back menu.
  final bool allowBeforeAfter;

  /// Shows an Add button in the header once something is picked; before
  /// that the header keeps the hint.
  final ValueChanged<KurumiDateQuery>? onAdd;
  final DateTime? firstDate;
  final DateTime? today;

  @override
  State<KurumiDateQueryPicker> createState() => _KurumiDateQueryPickerState();
}

class _KurumiDateQueryPickerState extends State<KurumiDateQueryPicker> {
  late KurumiDateUnit _unit = switch (widget.value) {
    final v? => _largestUnit(v, widget.units),
    null when widget.units.contains(widget.initialUnit) => widget.initialUnit,
    null => widget.units.first,
  };
  late _CalendarPages _pages = _CalendarPages(_unit, _first, _today);
  late PageController _controller = PageController(
    initialPage: _pages.indexOf(widget.value?.anchor ?? _today),
  );
  late int _page = _controller.initialPage;
  KurumiDateQuery? _emitted;

  DateTime get _today => widget.today ?? DateTime.now();
  DateTime get _first => widget.firstDate ?? DateTime(2005);

  KurumiDateQuery? get _value => switch (widget.value) {
    final v? when v.unit != _unit && v.canShowAs(_unit) => v.withUnit(_unit),
    final v => v,
  };

  @override
  void didUpdateWidget(KurumiDateQueryPicker oldWidget) {
    super.didUpdateWidget(oldWidget);

    final value = widget.value;
    if (value == oldWidget.value) return;

    final emitted = _emitted;
    _emitted = null;
    final fromOutside = switch ((value, emitted)) {
      (final v?, final e?) => v != e && v != e.withUnit(v.unit),
      _ => true,
    };

    switch (value) {
      case final v?
          when !v.canShowAs(_unit) ||
              (fromOutside && _largestUnit(v, widget.units) != _unit):
        _unit = _largestUnit(v, widget.units);
        _resetPages(v.anchor);
      case final v? when fromOutside:
        final target = _pages.indexOf(v.anchor);
        if (target != _page && _controller.hasClients) {
          _controller.jumpToPage(target);
        }
      case _:
        break;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _resetPages(DateTime focus) {
    _controller.dispose();
    _pages = _CalendarPages(_unit, _first, _today);
    _page = _pages.indexOf(focus);
    _controller = PageController(initialPage: _page);
  }

  void _emit(KurumiDateQuery value) {
    _emitted = value;
    widget.onChanged(value);
  }

  void _setUnit(KurumiDateUnit target) {
    if (target == _unit) return;
    final value = widget.value;

    setState(() {
      final focus = _value?.anchor ?? _pages.dateAt(_page);
      _unit = target;
      _resetPages(focus);
    });

    if (value != null && !value.canShowAs(target)) {
      _emit(value.withUnit(target));
    }
  }

  void _go(int delta) => _controller.animateToPage(
    (_page + delta).clamp(0, _pages.count - 1),
    duration: const Duration(milliseconds: 220),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labels = widget.labels;
    final formats = KurumiDateFormats.of(context);
    final material = MaterialLocalizations.of(context);
    final value = _value;
    final shown = _pages.dateAt(_page);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: widget.onAdd == null ? 30 : 36,
          padding: const EdgeInsets.symmetric(horizontal: _inset),
          child: Row(
            children: [
              if (widget.leading case final leading?) ...[
                leading,
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: switch (value) {
                    final value? => _ReadBack(
                      value: value,
                      labels: labels,
                      formats: formats,
                      onScopeChanged: widget.allowBeforeAfter
                          ? (scope) => _emit(value.withScope(scope))
                          : null,
                    ),
                    null => Text(
                      labels.hint(_unit, widget.allowRange),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.hintColor,
                      ),
                    ),
                  },
                ),
              ),
              if ((widget.onAdd, widget.value) case (
                final onAdd?,
                final picked?,
              )) ...[
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => onAdd(picked),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(labels.add),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            IconButton(
              tooltip: labels.previous ?? material.previousPageTooltip,
              onPressed: _page > 0 ? () => _go(-1) : null,
              icon: const KurumiIcon(KurumiIcons.chevronLeft),
            ),
            Expanded(
              child: Text(
                formats.page(shown, _unit),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: labels.next ?? material.nextPageTooltip,
              onPressed: _page < _pages.count - 1 ? () => _go(1) : null,
              icon: const KurumiIcon(KurumiIcons.chevronRight),
            ),
          ],
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          height: switch (_unit) {
            KurumiDateUnit.day =>
              _weekdayRowHeight +
                  _weeksIn(shown, material.firstDayOfWeekIndex) *
                      _dayCellHeight,
            KurumiDateUnit.month || KurumiDateUnit.year => _periodGridHeight,
          },
          child: PageView.builder(
            key: ValueKey(_unit),
            controller: _controller,
            itemCount: _pages.count,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) {
              final date = _pages.dateAt(index);

              return switch (_unit) {
                KurumiDateUnit.day => OverflowBox(
                  alignment: Alignment.topCenter,
                  maxHeight: double.infinity,
                  child: _DayGrid(
                    month: date,
                    value: value,
                    today: _today,
                    formats: formats,
                    onTap: (day) => _emit(
                      KurumiDateQuery.tap(
                        value,
                        day,
                        KurumiDateUnit.day,
                        allowRange: widget.allowRange,
                      ),
                    ),
                  ),
                ),
                final unit => _PeriodGrid(
                  first: date,
                  unit: unit,
                  value: value,
                  today: _today,
                  formats: formats,
                  onTap: (period) => _emit(
                    KurumiDateQuery.tap(
                      value,
                      period,
                      unit,
                      allowRange: widget.allowRange,
                    ),
                  ),
                ),
              };
            },
          ),
        ),
        if (widget.units.length > 1) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.fromLTRB(_inset, 0, _inset, _inset),
            child: LayoutBuilder(
              builder: (context, constraints) => KurumiSegmentedButton(
                key: ValueKey(_unit),
                fixedWidth: (constraints.maxWidth - 8) / widget.units.length,
                segments: {
                  for (final u in widget.units) u: labels.units[u] ?? u.name,
                },
                initialValue: _unit,
                onChanged: _setUnit,
              ),
            ),
          ),
        ] else
          const SizedBox(height: _inset),
      ],
    );
  }
}

/// The largest unit that shows [value] without changing it, so text such as
/// 2019-01-01..2021-12-31 opens on the year view.
KurumiDateUnit _largestUnit(
  KurumiDateQuery value,
  List<KurumiDateUnit> units,
) => units.lastWhere(value.canShowAs, orElse: () => value.unit);

const _weekdayRowHeight = 22.0;
const _inset = 10.0;
const _dayCellHeight = 46.0;
const _cellGap = 4.0;
const _periodCellHeight = 56.0;
const _periodGridHeight = 3 * _periodCellHeight;

/// Blank cells before the 1st of [month] when weeks start on
/// [firstDayOfWeek] (0 is Sunday, as in MaterialLocalizations).
int _leadingBlanks(DateTime month, int firstDayOfWeek) =>
    (DateTime(month.year, month.month).weekday % 7 - firstDayOfWeek) % 7;

int _weeksIn(DateTime month, int firstDayOfWeek) {
  final leading = _leadingBlanks(month, firstDayOfWeek);
  final days = DateTime(month.year, month.month + 1, 0).day;

  return ((leading + days) / 7).ceil();
}

class _CalendarPages {
  _CalendarPages(this.unit, DateTime first, this.last)
    : first = DateTime(first.year, first.month),
      count = switch (unit) {
        KurumiDateUnit.day => _monthsBetween(first, last) + 1,
        KurumiDateUnit.month => last.year - first.year + 1,
        KurumiDateUnit.year => ((last.year - first.year + 1) / 12).ceil(),
      };

  final KurumiDateUnit unit;
  final DateTime first;
  final DateTime last;
  final int count;

  int indexOf(DateTime date) => switch (unit) {
    KurumiDateUnit.day => _monthsBetween(first, date),
    KurumiDateUnit.month => date.year - first.year,
    KurumiDateUnit.year => count - 1 - (last.year - date.year) ~/ 12,
  }.clamp(0, count - 1);

  /// The first month, year or 12-year block shown on page [index]. Year
  /// pages end at the current year, so the last page is always full.
  DateTime dateAt(int index) => switch (unit) {
    KurumiDateUnit.day => DateTime(first.year, first.month + index),
    KurumiDateUnit.month => DateTime(first.year + index),
    KurumiDateUnit.year => DateTime(last.year - 11 - 12 * (count - 1 - index)),
  };

  static int _monthsBetween(DateTime a, DateTime b) =>
      (b.year - a.year) * 12 + b.month - a.month;
}

class _DayGrid extends StatelessWidget {
  const _DayGrid({
    required this.month,
    required this.value,
    required this.today,
    required this.formats,
    required this.onTap,
  });

  final DateTime month;
  final KurumiDateQuery? value;
  final DateTime today;
  final KurumiDateFormats formats;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final material = MaterialLocalizations.of(context);
    final firstDay = material.firstDayOfWeekIndex;
    final leading = _leadingBlanks(month, firstDay);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final todayDate = kurumiNormalizeDate(today, KurumiDateUnit.day);
    const off = KurumiDateCellState.off;
    KurumiDateCellState stateOf(DateTime date) => value?.cellState(date) ?? off;

    Widget cell(int slot) => switch (slot - leading + 1) {
      final day when day >= 1 && day <= days => switch (DateTime(
        month.year,
        month.month,
        day,
      )) {
        final date => _DateCell(
          label: formats.cell(date, KurumiDateUnit.day),
          semanticLabel: formats.date(date, KurumiDateUnit.day),
          state: stateOf(date),
          joinLeft: stateOf(date.add(const Duration(days: -1))) != off,
          joinRight: stateOf(date.add(const Duration(days: 1))) != off,
          isToday: date == todayDate,
          onTap: date.isAfter(todayDate) ? null : () => onTap(date),
        ),
      },
      _ => const SizedBox.shrink(),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _weekdayRowHeight,
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      material.narrowWeekdays[(firstDay + i) % 7],
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.hintColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (var row = 0; row < _weeksIn(month, firstDay); row++)
          SizedBox(
            height: _dayCellHeight,
            child: Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(child: cell(row * 7 + col)),
              ],
            ),
          ),
      ],
    );
  }
}

class _PeriodGrid extends StatelessWidget {
  const _PeriodGrid({
    required this.first,
    required this.unit,
    required this.value,
    required this.today,
    required this.formats,
    required this.onTap,
  });

  final DateTime first;
  final KurumiDateUnit unit;
  final KurumiDateQuery? value;
  final DateTime today;
  final KurumiDateFormats formats;
  final ValueChanged<DateTime> onTap;

  DateTime _at(int i) => switch (unit) {
    KurumiDateUnit.year => DateTime(first.year + i),
    _ => DateTime(first.year, first.month + i),
  };

  @override
  Widget build(BuildContext context) {
    final current = kurumiNormalizeDate(today, unit);
    const off = KurumiDateCellState.off;
    KurumiDateCellState stateOf(DateTime date) => value?.cellState(date) ?? off;

    return Column(
      children: [
        for (var row = 0; row < 3; row++)
          SizedBox(
            height: _periodCellHeight,
            child: Row(
              children: [
                for (var col = 0; col < 4; col++)
                  Expanded(
                    child: switch (row * 4 + col) {
                      final i => switch (_at(i)) {
                        final date => _DateCell(
                          label: formats.cell(date, unit),
                          semanticLabel: formats.date(date, unit),
                          state: stateOf(date),
                          joinLeft: stateOf(_at(i - 1)) != off,
                          joinRight: stateOf(_at(i + 1)) != off,
                          isToday: date == current,
                          onTap: date.isAfter(current)
                              ? null
                              : () => onTap(date),
                        ),
                      },
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DateCell extends StatelessWidget {
  const _DateCell({
    required this.label,
    required this.semanticLabel,
    required this.state,
    required this.isToday,
    required this.onTap,
    this.joinLeft = false,
    this.joinRight = false,
  });

  final String label;
  final String semanticLabel;
  final KurumiDateCellState state;
  final bool joinLeft;
  final bool joinRight;
  final bool isToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(10);
    final strip = colorScheme.primary.withValues(alpha: 0.18);

    final (background, foreground, weight) = switch ((state, onTap)) {
      (KurumiDateCellState.end, _) => (
        colorScheme.primary,
        colorScheme.onPrimary,
        FontWeight.w700,
      ),
      (KurumiDateCellState.edge, _) => (
        Colors.transparent,
        Color.lerp(colorScheme.primary, colorScheme.onSurface, 0.45)!,
        FontWeight.w700,
      ),
      (KurumiDateCellState.inside, _) => (
        Colors.transparent,
        colorScheme.onSurface,
        FontWeight.w500,
      ),
      (KurumiDateCellState.off, null) => (
        Colors.transparent,
        colorScheme.onSurface.withValues(alpha: 0.32),
        FontWeight.w500,
      ),
      (KurumiDateCellState.off, _) => (
        Colors.transparent,
        colorScheme.onSurface,
        FontWeight.w500,
      ),
    };

    return Semantics(
      button: true,
      selected: state != KurumiDateCellState.off,
      enabled: onTap != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: _cellGap / 2),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: switch ((state, joinLeft, joinRight)) {
                (KurumiDateCellState.off || KurumiDateCellState.edge, _, _) ||
                (_, false, false) => null,
                (_, final left, final right) => LinearGradient(
                  stops: const [0, 0.5, 0.5, 1],
                  colors: [
                    if (left) strip else Colors.transparent,
                    if (left) strip else Colors.transparent,
                    if (right) strip else Colors.transparent,
                    if (right) strip else Colors.transparent,
                  ],
                ),
              },
            ),
            child: Material(
              color: background,
              borderRadius: state == KurumiDateCellState.end ? radius : null,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: Container(
                  alignment: Alignment.center,
                  decoration: switch (state) {
                    KurumiDateCellState.edge => BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: colorScheme.primary, width: 2),
                    ),
                    KurumiDateCellState.off when isToday => BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: colorScheme.outline),
                    ),
                    _ => null,
                  },
                  child: Text(
                    label,
                    style: TextStyle(
                      color: foreground,
                      fontWeight: weight,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadBack extends StatefulWidget {
  const _ReadBack({
    required this.value,
    required this.labels,
    required this.formats,
    required this.onScopeChanged,
  });

  final KurumiDateQuery value;
  final KurumiDateQueryLabels labels;
  final KurumiDateFormats formats;

  /// Null shows the value without a menu.
  final ValueChanged<KurumiDateScope>? onScopeChanged;

  @override
  State<_ReadBack> createState() => _ReadBackState();
}

class _ReadBackState extends State<_ReadBack> {
  final _menu = AnchorController();

  @override
  void dispose() {
    _menu.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = Text(
      widget.formats.describe(widget.value, widget.labels),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
    );

    return switch ((widget.value.scope, widget.onScopeChanged)) {
      (null, _) || (_, null) => Align(
        alignment: Alignment.centerLeft,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: text,
          ),
        ),
      ),
      (final current?, final onScopeChanged?) => KurumiAnchor(
        controller: _menu,
        placement: Placement.bottomStart,
        overlayBuilder: (context) => IntrinsicWidth(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final scope in KurumiDateScope.values)
                  _ScopeItem(
                    label: widget.formats.scope(
                      widget.value,
                      scope,
                      widget.labels,
                    ),
                    selected: scope == current,
                    onTap: () {
                      _menu.hide();
                      if (scope != current) onScopeChanged(scope);
                    },
                  ),
              ],
            ),
          ),
        ),
        child: Material(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _menu.toggle,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: text),
                  const SizedBox(width: 2),
                  const KurumiIcon(KurumiIcons.dropdown, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    };
  }
}

class _ScopeItem extends StatelessWidget {
  const _ScopeItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: selected
                    ? KurumiIcon(
                        KurumiIcons.check,
                        size: 18,
                        color: colorScheme.primary,
                      )
                    : null,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
