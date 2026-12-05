// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import 'metatag.dart';

sealed class MetatagFilter extends Equatable {
  const MetatagFilter();

  bool accepts(Metatag tag);
}

final class AllMetatags extends MetatagFilter {
  const AllMetatags();

  @override
  bool accepts(Metatag tag) => true;

  @override
  List<Object?> get props => [];
}

final class FreeMetatags extends MetatagFilter {
  const FreeMetatags();

  @override
  bool accepts(Metatag tag) => tag.isFree;

  @override
  List<Object?> get props => [];
}

final class GroupMetatags extends MetatagFilter {
  const GroupMetatags(this.group);

  final MetatagGroup group;

  @override
  bool accepts(Metatag tag) => tag.group == group;

  @override
  List<Object?> get props => [group];
}

class MetatagHit extends Equatable {
  const MetatagHit({
    required this.tag,
    this.nameMatchStart,
  });

  final Metatag tag;
  final int? nameMatchStart;

  @override
  List<Object?> get props => [tag, nameMatchStart];
}

class MetatagSection extends Equatable {
  const MetatagSection({
    required this.group,
    required this.hits,
  });

  final MetatagGroup? group;
  final List<MetatagHit> hits;

  @override
  List<Object?> get props => [group, hits];
}

class MetatagPickerState extends Equatable {
  const MetatagPickerState({
    required this.metatags,
    required this.query,
    required this.filter,
  });

  factory MetatagPickerState.initial(List<Metatag> metatags) =>
      MetatagPickerState(
        metatags: metatags,
        query: '',
        filter: const AllMetatags(),
      );

  final List<Metatag> metatags;
  final String query;
  final MetatagFilter filter;

  String get normalizedQuery => query.trim().toLowerCase();

  bool get isSearching => normalizedQuery.isNotEmpty;

  MetatagPickerState withQuery(String value) =>
      MetatagPickerState(metatags: metatags, query: value, filter: filter);

  MetatagPickerState withFilter(MetatagFilter value) =>
      MetatagPickerState(metatags: metatags, query: query, filter: value);

  List<MetatagFilter> get filters => [
    const AllMetatags(),
    if (metatags.any((tag) => tag.isFree)) const FreeMetatags(),
    for (final group in MetatagGroup.values)
      if (metatags.any((tag) => tag.group == group)) GroupMetatags(group),
  ];

  int countFor(MetatagFilter value) =>
      _ranked().where((hit) => value.accepts(hit.tag)).length;

  List<MetatagSection> get sections {
    final hits = _ranked().where((hit) => filter.accepts(hit.tag)).toList();

    if (isSearching || filter is GroupMetatags) {
      return [
        if (hits.isNotEmpty) MetatagSection(group: null, hits: hits),
      ];
    }

    return [
      for (final group in [...MetatagGroup.values, null])
        if (hits.where((hit) => hit.tag.group == group).toList()
            case final groupHits when groupHits.isNotEmpty)
          MetatagSection(group: group, hits: groupHits),
    ];
  }

  List<MetatagHit> _ranked() {
    final q = normalizedQuery;
    if (q.isEmpty) {
      return [for (final tag in metatags) MetatagHit(tag: tag)];
    }

    final buckets = List.generate(5, (_) => <MetatagHit>[]);
    for (final tag in metatags) {
      final name = tag.name.toLowerCase();
      final aliases = tag.aliases.map((e) => e.toLowerCase());
      final nameIndex = name.indexOf(q);
      final hit = MetatagHit(
        tag: tag,
        nameMatchStart: nameIndex >= 0 ? nameIndex : null,
      );

      final rank = switch (nameIndex) {
        _ when name == q || aliases.contains(q) => 0,
        0 => 1,
        _ when aliases.any((a) => a.startsWith(q)) => 2,
        > 0 => 3,
        _ when aliases.any((a) => a.contains(q)) => 4,
        _ => null,
      };

      if (rank != null) buckets[rank].add(hit);
    }

    return buckets.expand((e) => e).toList();
  }

  @override
  List<Object?> get props => [metatags, query, filter];
}
