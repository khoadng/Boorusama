// Package imports:
import 'package:equatable/equatable.dart';
import 'package:kurumi/kurumi.dart';

// Project imports:
import 'metatag.dart';
import 'metatag_comparison.dart';
import 'metatag_value_syntax.dart';

enum MetatagDateSyntax {
  /// `date:2024-05-10`, `date:a..b`, `date:>2024-05-10`.
  range,

  /// Like [range] but Before and After are written as open ranges,
  /// `date:..2024-05-09` and `date:2024-05-11..`.
  openRange,

  /// Only closed ranges whose end is excluded, `date:2024-05-10..2024-05-11`
  /// for one day. A single date is written plainly and left to the site's
  /// query composer. No Before or After.
  exclusiveRange,

  /// The comparison goes into the name, `created_at.gte:2024-05-10` or
  /// `posted>=2024-05-10`, using the catalog's comparison tokens. One value
  /// can't hold a range.
  suffix,
}

/// What a metatag's value means, read from the `value` entry of its config.
/// Metatags without one keep plain text suggestions.
sealed class MetatagValueFormat extends Equatable {
  const MetatagValueFormat();

  static MetatagValueFormat? fromYaml(Object? data) => switch (data) {
    final Map map => switch (map['type']) {
      'date' => MetatagDateFormat(
        syntax: switch (map['syntax']) {
          'open-range' => MetatagDateSyntax.openRange,
          'exclusive-range' => MetatagDateSyntax.exclusiveRange,
          'suffix' => MetatagDateSyntax.suffix,
          _ => MetatagDateSyntax.range,
        },
        periods: map['periods'] == true,
        unitLimit: switch (map['units']) {
          final List units => [
            for (final unit in KurumiDateUnit.values)
              if (units.contains(unit.name)) unit,
          ],
          _ => null,
        },
      ),
      'number' => const MetatagNumberFormat(),
      'relative-time' => const MetatagRelativeTimeFormat(),
      _ => null,
    },
    _ => null,
  };

  /// Reads [token] (without a leading `-` or `~`) when it belongs to [tag].
  MetatagValueInput? read(
    String token,
    Metatag tag, {
    MetatagComparison? comparison,
  });
}

class MetatagNumberFormat extends MetatagValueFormat {
  const MetatagNumberFormat();

  static final _pattern = RegExp(r'^(>=|<=|>|<)?(-?[0-9]*)$');

  @override
  MetatagNumberInput? read(
    String token,
    Metatag tag, {
    MetatagComparison? comparison,
  }) {
    final parts = _readNamed(token, tag);
    if (parts == null) return null;
    final (name, raw) = parts;
    final match = _pattern.firstMatch(raw);
    if (match == null) return null;
    return MetatagNumberInput(
      tag: tag,
      raw: raw,
      name: name,
      comparator: match[1] ?? '',
      number: match[2]!,
    );
  }

  @override
  List<Object?> get props => const [];
}

final class MetatagNumberInput extends MetatagValueInput {
  const MetatagNumberInput({
    required super.tag,
    required super.raw,
    required this.name,
    required this.comparator,
    required this.number,
  });

  final String name;
  final String comparator;
  final String number;

  @override
  bool get isPickable => true;
}

class MetatagDateFormat extends MetatagValueFormat {
  const MetatagDateFormat({
    required this.syntax,
    this.periods = false,
    this.unitLimit,
  });

  final MetatagDateSyntax syntax;

  /// The site reads `2024` and `2024-05` as a whole year or month.
  final bool periods;

  /// Views the site can handle, when fewer than the syntax allows; for
  /// example a site that times out on spans of whole months.
  final List<KurumiDateUnit>? unitLimit;

  /// One value can hold a span such as `a..b`.
  bool get allowRange => syntax != MetatagDateSyntax.suffix;

  bool get allowBeforeAfter => syntax != MetatagDateSyntax.exclusiveRange;

  /// Whole months and years need a span or [periods].
  List<KurumiDateUnit> get units => switch ((
    unitLimit,
    allowRange || periods,
  )) {
    (final limit?, _) when limit.isNotEmpty => limit,
    (_, true) => KurumiDateUnit.values,
    (_, false) => const [KurumiDateUnit.day],
  };

  @override
  MetatagDateInput? read(
    String token,
    Metatag tag, {
    MetatagComparison? comparison,
  }) => switch (syntax) {
    MetatagDateSyntax.range ||
    MetatagDateSyntax.openRange => switch (_readNamed(token, tag)) {
      (final name, final raw) => MetatagDateInput(
        tag: tag,
        raw: raw,
        value: parseDateRange(raw),
        format: this,
        write: (value) =>
            '$name:${formatDateRange(value, operators: syntax == MetatagDateSyntax.range)}',
      ),
      null => null,
    },
    MetatagDateSyntax.exclusiveRange => switch (_readNamed(token, tag)) {
      (final name, final raw) => MetatagDateInput(
        tag: tag,
        raw: raw,
        value: parseDateExclusiveRange(raw),
        format: this,
        write: (value) => '$name:${formatDateExclusiveRange(value)}',
      ),
      null => null,
    },
    MetatagDateSyntax.suffix => switch ((
      comparison,
      _readComparison(token, tag, comparison),
    )) {
      (final comparison?, (final name, final comparator, final raw)) =>
        MetatagDateInput(
          tag: tag,
          raw: raw,
          value: parseDateComparison(comparator, raw),
          format: this,
          write: (value) {
            final (comparator, text) = formatDateComparison(value);

            return '${metatagQueryText(comparison.prefix(name, comparator))}$text';
          },
        ),
      _ => null,
    },
  };

  @override
  List<Object?> get props => [syntax, periods, unitLimit];
}

class MetatagRelativeTimeFormat extends MetatagValueFormat {
  const MetatagRelativeTimeFormat();

  @override
  MetatagRelativeTimeInput? read(
    String token,
    Metatag tag, {
    MetatagComparison? comparison,
  }) => switch (_readNamed(token, tag)) {
    (final name, final raw) => MetatagRelativeTimeInput(
      tag: tag,
      raw: raw,
      value: parseRelativeTime(raw),
      write: (value) => '$name:${formatRelativeTime(value)}',
    ),
    null => null,
  };

  @override
  List<Object?> get props => [];
}

/// A token being typed for a metatag with a known value. Its value is null
/// when [raw] is empty or can't be read.
sealed class MetatagValueInput {
  const MetatagValueInput({required this.tag, required this.raw});

  final Metatag tag;
  final String raw;

  /// Whether a picker can stand in for the text: nothing typed yet, or text
  /// it understands.
  bool get isPickable;
}

final class MetatagDateInput extends MetatagValueInput {
  const MetatagDateInput({
    required super.tag,
    required super.raw,
    required this.value,
    required this.format,
    required this.write,
  });

  final KurumiDateQuery? value;
  final MetatagDateFormat format;
  final String Function(KurumiDateQuery value) write;

  @override
  bool get isPickable => raw.isEmpty || value != null;
}

final class MetatagRelativeTimeInput extends MetatagValueInput {
  const MetatagRelativeTimeInput({
    required super.tag,
    required super.raw,
    required this.value,
    required this.write,
  });

  final KurumiRelativeTime? value;
  final String Function(KurumiRelativeTime value) write;

  @override
  bool get isPickable => raw.isEmpty || value != null;
}

/// `name:value` for any of [tag]'s names, keeping the name as typed.
(String, String)? _readNamed(String token, Metatag tag) {
  final lower = token.toLowerCase();

  for (final name in tag.names) {
    if (lower.startsWith('${name.toLowerCase()}:')) {
      return (
        token.substring(0, name.length),
        token.substring(name.length + 1),
      );
    }
  }

  return null;
}

/// `name:value` or `name<token>:value`, such as `created_at.gte:2024`.
(String, MetatagComparator, String)? _readComparison(
  String token,
  Metatag tag,
  MetatagComparison? comparison,
) {
  if (comparison == null) return null;
  final lower = token.toLowerCase();
  final suffixes = [
    for (final c in comparison.comparators)
      (c, metatagQueryText(comparison.prefix('', c))),
  ]..sort((a, b) => b.$2.length.compareTo(a.$2.length));

  for (final name in tag.names) {
    final n = name.toLowerCase();
    if (!lower.startsWith(n)) continue;
    final rest = lower.substring(n.length);

    for (final (comparator, suffix) in suffixes) {
      if (rest.startsWith(suffix)) {
        return (
          token.substring(0, name.length),
          comparator,
          token.substring(name.length + suffix.length),
        );
      }
    }
  }

  return null;
}
