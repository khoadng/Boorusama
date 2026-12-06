// Package imports:
import 'package:booru_clients/generated.dart';
import 'package:equatable/equatable.dart';

// Project imports:
import 'metatag.dart';
import 'metatag_comparison.dart';
import 'metatag_value.dart';

class MetatagCatalog extends Equatable {
  const MetatagCatalog({
    required this.metatags,
    required this.defaults,
    this.cheatsheet,
    this.siteCheatsheets = const {},
    this.hasTagLimit = false,
    this.comparison,
  });

  factory MetatagCatalog.fromConfig(
    BooruYamlConfig config, {
    MetatagComparison? comparison,
  }) => MetatagCatalog.fromYaml(
    config.metatags,
    comparison: comparison,
    siteCheatsheets: {
      for (final site in config.sites)
        if (Uri.tryParse(site.url)?.host case final host?
            when site.metadata.containsKey(_siteCheatsheetKey))
          host: switch (site.metadata[_siteCheatsheetKey]) {
            final String s => s,
            _ => null,
          },
    },
  );

  factory MetatagCatalog.fromYaml(
    Map<String, dynamic>? data, {
    Map<String, String?> siteCheatsheets = const {},
    MetatagComparison? comparison,
  }) {
    final hasTagLimit = data?['tag-limit'] == true;
    final groups = switch (data?['groups']) {
      final Map groups => groups,
      _ => const {},
    };

    return MetatagCatalog(
      metatags: [
        for (final MapEntry(:key, :value) in groups.entries)
          if (value is List)
            for (final item in value)
              ?_parseMetatag(
                item,
                _parseGroup(key),
                allowFree: hasTagLimit,
              ),
      ],
      defaults: _parseStrings(data?['defaults']),
      cheatsheet: switch (data?['cheatsheet']) {
        final String s when s.isNotEmpty => s,
        _ => null,
      },
      siteCheatsheets: siteCheatsheets,
      hasTagLimit: hasTagLimit,
      comparison: comparison,
    );
  }

  static const empty = MetatagCatalog(metatags: [], defaults: []);

  final List<Metatag> metatags;
  final List<String> defaults;

  final String? cheatsheet;

  final Map<String, String?> siteCheatsheets;
  final bool hasTagLimit;

  /// How the site writes `>`, `>=` and friends, for metatags that put the
  /// comparison into the name.
  final MetatagComparison? comparison;

  List<Metatag> get freeMetatags => [
    for (final tag in metatags)
      if (tag.isFree) tag,
  ];

  /// The metatag being typed in [text] when it has a known value, such as
  /// `date:2024-05-10`. A leading `-` or `~` is left out.
  MetatagValueInput? readValue(String text) {
    for (final tag in metatags) {
      if (tag.value?.read(text, tag, comparison: comparison)
          case final input?) {
        return input;
      }
    }

    return null;
  }

  /// The first metatag that takes a date, offered as a way to pick exact
  /// dates from a relative time.
  Metatag? get dateMetatag =>
      metatags.where((tag) => tag.value is MetatagDateFormat).firstOrNull;

  Uri? cheatsheetFor(String siteUrl) {
    final base = Uri.tryParse(siteUrl.endsWith('/') ? siteUrl : '$siteUrl/');
    if (base == null) return null;

    final link = siteCheatsheets.containsKey(base.host)
        ? siteCheatsheets[base.host]
        : cheatsheet;

    return switch (link) {
      final String link when link.isNotEmpty => base.resolve(link),
      _ => null,
    };
  }

  @override
  List<Object?> get props => [
    metatags,
    defaults,
    cheatsheet,
    siteCheatsheets,
    hasTagLimit,
    comparison,
  ];
}

const _siteCheatsheetKey = 'metatags-cheatsheet';

MetatagGroup? _parseGroup(Object? value) => switch (value) {
  final String name => MetatagGroup.values.asNameMap()[name],
  _ => null,
};

Metatag? _parseMetatag(
  Object? value,
  MetatagGroup? group, {
  required bool allowFree,
}) => switch (value) {
  {'name': final String name} && final Map map when name.isNotEmpty => Metatag(
    name: name,
    description: switch (map['description']) {
      final String s => s,
      _ => '',
    },
    example: switch (map['example']) {
      final String s => s,
      _ => '',
    },
    isFree: allowFree && map['free'] == true,
    isComparable: map['compare'] == true,
    group: group,
    aliases: _parseStrings(map['aliases']),
    value: MetatagValueFormat.fromYaml(map['value']),
  ),
  _ => null,
};

List<String> _parseStrings(Object? value) => switch (value) {
  final List list => list.whereType<String>().toList(),
  _ => const [],
};
