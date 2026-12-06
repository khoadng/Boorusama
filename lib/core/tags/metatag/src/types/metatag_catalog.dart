// Package imports:
import 'package:booru_clients/generated.dart';
import 'package:equatable/equatable.dart';

// Project imports:
import 'metatag.dart';

class MetatagCatalog extends Equatable {
  const MetatagCatalog({
    required this.metatags,
    required this.defaults,
    this.cheatsheet,
    this.siteCheatsheets = const {},
  });

  factory MetatagCatalog.fromConfig(BooruYamlConfig config) =>
      MetatagCatalog.fromYaml(
        config.metatags,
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
  }) {
    final groups = switch (data?['groups']) {
      final Map groups => groups,
      _ => const {},
    };

    return MetatagCatalog(
      metatags: [
        for (final MapEntry(:key, :value) in groups.entries)
          if (value is List)
            for (final item in value) ?_parseMetatag(item, _parseGroup(key)),
      ],
      defaults: _parseStrings(data?['defaults']),
      cheatsheet: switch (data?['cheatsheet']) {
        final String s when s.isNotEmpty => s,
        _ => null,
      },
      siteCheatsheets: siteCheatsheets,
    );
  }

  static const empty = MetatagCatalog(metatags: [], defaults: []);

  final List<Metatag> metatags;
  final List<String> defaults;

  /// Absolute, or relative to the site url.
  final String? cheatsheet;

  /// Per-host overrides; a null value means the site has no cheatsheet.
  final Map<String, String?> siteCheatsheets;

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
  List<Object?> get props => [metatags, defaults, cheatsheet, siteCheatsheets];
}

const _siteCheatsheetKey = 'metatags-cheatsheet';

MetatagGroup? _parseGroup(Object? value) => switch (value) {
  final String name => MetatagGroup.values.asNameMap()[name],
  _ => null,
};

Metatag? _parseMetatag(Object? value, MetatagGroup? group) => switch (value) {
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
    isFree: map['free'] == true,
    group: group,
    aliases: _parseStrings(map['aliases']),
  ),
  _ => null,
};

List<String> _parseStrings(Object? value) => switch (value) {
  final List list => list.whereType<String>().toList(),
  _ => const [],
};
