// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../configs/config/providers.dart';
import '../../options/types.dart';
import '../../queries/types.dart';
import '../../selected_tags/selected_tag_controller.dart';
import '../../selected_tags/types.dart';
import 'data/providers.dart';
import 'types/search_history.dart';
import 'types/search_history_repository.dart';

final searchHistoryProvider =
    AsyncNotifierProvider<SearchHistoryNotifier, SearchHistoryState>(
      SearchHistoryNotifier.new,
    );

class SearchHistoryNotifier extends AsyncNotifier<SearchHistoryState> {
  @override
  Future<SearchHistoryState> build() async {
    final repo = await ref.watch(searchHistoryRepoProvider.future);
    final histories = await repo.getHistories();

    return SearchHistoryState.initial().copyWith(
      histories: histories,
      filteredHistories: histories,
    );
  }

  Future<void> clearHistories() => _mutate((repo) async {
    if (!await repo.clearAll()) throw Exception('Could not clear history');
    return const [];
  });

  Future<void> addHistoryFromController(
    SelectedTagController controller, {
    SearchOptionValues options = SearchOptionValues.empty,
  }) async {
    switch (controller.tags) {
      case []:
        return;
      case [final tag] when tag.isExpression:
        await addHistory(tag.originalTag, options: options);
      case final tags:
        await addHistory(
          jsonEncode([for (final tag in tags) tag.originalTag]),
          queryType: QueryType.list,
          options: options,
        );
    }
  }

  Future<void> addHistory(
    String history, {
    QueryType queryType = QueryType.simple,
    SearchOptionValues options = SearchOptionValues.empty,
  }) async {
    // ignore empty history
    if (history.trim().isEmpty) return;

    final config = ref.readConfigAuth;
    await _mutate(
      (repo) => repo.addHistory(
        history,
        queryType: queryType,
        siteUrl: searchSiteOf(config.url),
        booruTypeName: config.booruType.name,
        options: options,
      ),
    );
  }

  Future<void> removeHistory(SearchHistory history) =>
      _mutate((repo) => repo.removeHistory(history));

  Future<void> _mutate(
    Future<List<SearchHistory>> Function(SearchHistoryRepository) edit,
  ) async {
    if (state.hasError) return;
    try {
      final initial = await future;
      final repo = await ref.read(searchHistoryRepoProvider.future);
      final histories = await edit(repo);
      final pattern = (state.valueOrNull ?? initial).currentQuery;
      state = AsyncData(
        SearchHistoryState(
          histories: histories,
          filteredHistories: _filter(histories, pattern),
          currentQuery: pattern,
        ),
      );
    } on Exception catch (error, stack) {
      // History is a side effect. A failed write must not break a search.
      state = AsyncError(error, stack);
    }
  }

  List<SearchHistory> _filter(List<SearchHistory> histories, String pattern) =>
      pattern.isEmpty
      ? histories
      : histories.where((e) => e.query.contains(pattern)).toList();

  void filterHistories(String pattern) {
    final currentState = state.valueOrNull;

    if (currentState == null) return;

    state = AsyncData(
      currentState.copyWith(
        currentQuery: pattern,
        filteredHistories: _filter(currentState.histories, pattern),
      ),
    );
  }

  void resetFilter() {
    final query = state.valueOrNull?.currentQuery ?? '';

    if (query.isEmpty) return;

    filterHistories('');
  }
}

class SearchHistoryState {
  SearchHistoryState({
    required this.histories,
    required this.filteredHistories,
    required this.currentQuery,
  });

  SearchHistoryState.initial()
    : histories = [],
      filteredHistories = [],
      currentQuery = '';

  final List<SearchHistory> histories;
  final List<SearchHistory> filteredHistories;
  final String currentQuery;

  SearchHistoryState copyWith({
    List<SearchHistory>? histories,
    List<SearchHistory>? filteredHistories,
    String? currentQuery,
  }) {
    return SearchHistoryState(
      histories: histories ?? this.histories,
      filteredHistories: filteredHistories ?? this.filteredHistories,
      currentQuery: currentQuery ?? this.currentQuery,
    );
  }
}
