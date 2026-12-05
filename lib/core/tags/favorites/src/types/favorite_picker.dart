// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import 'favorite_tag.dart';

class FavoriteDraft extends Equatable {
  const FavoriteDraft(this.name, {this.isRaw = false});

  static FavoriteDraft? fromInput(String input, {required bool isRaw}) =>
      switch (input.trim()) {
        '' => null,
        final name => FavoriteDraft(name, isRaw: isRaw),
      };

  final String name;
  final bool isRaw;

  @override
  List<Object?> get props => [name, isRaw];
}

class FavoriteListSummary extends Equatable {
  const FavoriteListSummary({
    required this.name,
    required this.count,
    required this.lastUsed,
  });

  static List<FavoriteListSummary> fromFavorites(List<FavoriteTag> favorites) {
    final counts = <String, int>{};
    final lastUsed = <String, DateTime>{};

    for (final favorite in favorites) {
      final usedAt = favorite.updatedAt ?? favorite.createdAt;
      for (final list in {...?favorite.labels}) {
        counts[list] = (counts[list] ?? 0) + 1;
        lastUsed[list] = switch (lastUsed[list]) {
          final previous? when previous.isAfter(usedAt) => previous,
          _ => usedAt,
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

class FavoritePickerSaved {
  const FavoritePickerSaved(this.lists, {this.draft});

  final Set<String> lists;
  final FavoriteDraft? draft;
}

class FavoritePickerState extends Equatable {
  const FavoritePickerState({
    required this.isEditing,
    required this.picked,
    this.filter = '',
  });

  factory FavoritePickerState.initial({
    required List<FavoriteDraft> drafts,
    required List<FavoriteTag> favorites,
  }) {
    final existing = switch (drafts) {
      [final draft] => favorites.where((e) => e.name == draft.name).firstOrNull,
      _ => null,
    };

    return FavoritePickerState(
      isEditing: existing != null,
      picked: {...?existing?.labels},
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
