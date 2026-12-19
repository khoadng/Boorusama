// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../../../../search/options/types.dart';
import '../../../../search/queries/types.dart';
import '../../../../search/saved/types.dart';

class FavoriteListSummary extends Equatable {
  const FavoriteListSummary({
    required this.name,
    required this.count,
    required this.lastUsed,
  });

  static List<FavoriteListSummary> fromSearches(List<SavedSearch> searches) {
    final counts = <String, int>{};
    final lastUsed = <String, DateTime>{};

    for (final search in searches) {
      for (final list in {...search.collections}) {
        counts[list] = (counts[list] ?? 0) + 1;
        lastUsed[list] = switch (lastUsed[list]) {
          final previous? when previous.isAfter(search.updatedAt) => previous,
          _ => search.updatedAt,
        };
      }
    }

    return [
      for (final MapEntry(key: name, value: count) in counts.entries)
        FavoriteListSummary(
          name: name,
          count: count,
          lastUsed: lastUsed[name]!,
        ),
    ]..sort(
      (a, b) => switch (b.lastUsed.compareTo(a.lastUsed)) {
        0 => a.name.compareTo(b.name),
        final order => order,
      },
    );
  }

  final String name;
  final int count;
  final DateTime lastUsed;

  @override
  List<Object?> get props => [name, count, lastUsed];
}

sealed class FavoritePickerSubject {
  const FavoritePickerSubject();
}

final class FavoritePickerAdd extends FavoritePickerSubject {
  const FavoritePickerAdd(this.draft);

  final SavedSearchDraft draft;
}

final class FavoritePickerEdit extends FavoritePickerSubject {
  const FavoritePickerEdit({
    required this.site,
    required this.booruTypeName,
    required this.language,
    this.search,
  });

  final SavedSearch? search;
  final String site;
  final String booruTypeName;
  final QueryLanguage language;

  String get siteOfSearch => switch (search?.siteUrl) {
    final siteUrl? when siteUrl.isNotEmpty => siteUrl,
    _ => site,
  };

  String get initialQuery => switch (search) {
    final search? => language.formatForEdit(search.tags),
    null => '',
  };

  List<String> readQuery(String query) => language.parseQuery(query);
}

class FavoritePickerSaved extends Equatable {
  const FavoritePickerSaved({
    required this.collections,
    this.name,
    this.query,
    this.dropOptions = false,
    this.everywhere,
  });

  final Set<String> collections;
  final String? name;
  final String? query;
  final bool dropOptions;
  final bool? everywhere;

  SavedSearchDraft toDraft(SavedSearchDraft draft) => draft.copyWith(
    name: () => name,
    collections: collections.toList(),
  );

  SavedSearchDraft? toNewDraft(FavoritePickerEdit subject) {
    final trimmed = query?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;

    final tags = subject.readQuery(trimmed);
    if (tags.isEmpty) return null;

    return SavedSearchDraft(
      name: name,
      tags: tags,
      siteUrl: (everywhere ?? false) ? '' : subject.site,
      booruTypeName: subject.booruTypeName,
      collections: collections.toList(),
    );
  }

  SavedSearch? applyTo(SavedSearch search, FavoritePickerEdit subject) {
    final trimmed = query?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;

    final tags = trimmed == subject.initialQuery
        ? search.tags
        : subject.readQuery(trimmed);
    if (tags.isEmpty) return null;

    return search.copyWith(
      name: () => name,
      tags: tags,
      options: dropOptions ? SearchOptionValues.empty : search.options,
      siteUrl: switch (everywhere) {
        true => '',
        false => subject.siteOfSearch,
        null => search.siteUrl,
      },
      booruTypeName: switch (search.booruTypeName) {
        '' => subject.booruTypeName,
        final type => type,
      },
      collections: collections.toList(),
    );
  }

  @override
  List<Object?> get props => [
    collections,
    name,
    query,
    dropOptions,
    everywhere,
  ];
}

class FavoritePickerState extends Equatable {
  const FavoritePickerState({
    required this.isEditing,
    required this.picked,
    this.filter = '',
  });

  factory FavoritePickerState.initial({
    required FavoritePickerSubject subject,
    required List<SavedSearch> searches,
    required QueryLanguage language,
    String initialCollection = '',
  }) {
    final existing = switch (subject) {
      FavoritePickerAdd(:final draft) =>
        searches
            .where(
              (e) => e.isSameAs(draft, language: language),
            )
            .firstOrNull,
      FavoritePickerEdit(:final search) => search,
    };

    return FavoritePickerState(
      isEditing: existing != null,
      picked: {
        ...?existing?.collections,
        if (existing == null && initialCollection.isNotEmpty) initialCollection,
      },
    );
  }

  final bool isEditing;
  final Set<String> picked;
  final String filter;

  List<FavoriteListSummary> visibleLists(List<FavoriteListSummary> lists) {
    final query = filter.trim().toLowerCase();
    if (query.isEmpty) return lists;
    return lists.where((e) => e.name.toLowerCase().contains(query)).toList();
  }

  FavoritePickerState toggle(String list) => _copyWith(
    picked: picked.contains(list)
        ? ({...picked}..remove(list))
        : {...picked, list},
  );

  FavoritePickerState check(String list) =>
      _copyWith(picked: {...picked, list});

  FavoritePickerState withFilter(String value) => _copyWith(filter: value);

  FavoritePickerState _copyWith({
    Set<String>? picked,
    String? filter,
  }) => FavoritePickerState(
    isEditing: isEditing,
    picked: picked ?? this.picked,
    filter: filter ?? this.filter,
  );

  @override
  List<Object?> get props => [isEditing, picked, filter];
}

String? favoriteNameFrom(String text) => switch (text.trim()) {
  '' => null,
  final name => name,
};
