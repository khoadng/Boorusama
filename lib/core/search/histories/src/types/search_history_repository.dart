// Project imports:
import '../../../options/types.dart';
import '../../../selected_tags/types.dart';
import 'search_history.dart';

const kSearchHistoryTable = 'search_history';

abstract class SearchHistoryRepository {
  Future<List<SearchHistory>> getHistories();
  Future<List<SearchHistory>> addHistory(
    String query, {
    required QueryType queryType,
    required String booruTypeName,
    required String siteUrl,
    SearchOptionValues options = SearchOptionValues.empty,
  });
  Future<List<SearchHistory>> removeHistory(SearchHistory history);
  Future<bool> clearAll();
}
