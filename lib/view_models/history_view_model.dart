import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:collection/collection.dart';
import 'package:listmate/repositories/history_repository.dart';
import 'package:listmate/repositories/title_repository.dart';
import 'package:listmate/services/active_list_prefs.dart';

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel({
    HistoryRepository? historyRepository,
    TitleRepository? titleRepository,
    ActiveListPrefs? activeListPrefs,
  }) : _historyRepository = historyRepository ?? HistoryRepository(),
       _titleRepository = titleRepository ?? TitleRepository(),
       _activeListPrefs = activeListPrefs ?? ActiveListPrefs();

  final HistoryRepository _historyRepository;
  final TitleRepository _titleRepository;
  final ActiveListPrefs _activeListPrefs;

  List<Map<String, dynamic>> _historyList = [];
  String _searchQuery = '';
  String? _selectedMonth;
  bool _isLoading = true;

  List<Map<String, dynamic>> get historyList => _historyList;
  String get searchQuery => _searchQuery;
  String? get selectedMonth => _selectedMonth;
  bool get isLoading => _isLoading;

  void setSearchQuery(String query) {
    _searchQuery = query.toLowerCase();
    notifyListeners();
  }

  void setSelectedMonth(String? month) {
    _selectedMonth = month;
    notifyListeners();
  }

  Future<void> loadHistory() async {
    if (_historyList.isEmpty) {
      _isLoading = true;
      notifyListeners();
    }

    _historyList = await _historyRepository.getAllHistoryRecords();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateHistoryTitle({
    required int historyId,
    required String newTitle,
  }) async {
    await _historyRepository.updateHistoryTitle(
      historyId: historyId,
      newTitle: newTitle,
    );
    await loadHistory();
  }

  Future<void> deleteHistory(int historyId) async {
    final row = await _historyRepository.getHistoryById(historyId);
    if (row != null && _intFromDb(row['is_pending']) == 1) {
      final titleId = row['title_id'] as int;
      await _titleRepository.deleteListById(titleId);
      await _activeListPrefs.clearIfMatches(titleId);
    } else {
      await _historyRepository.deleteHistory(historyId);
    }
    await loadHistory();
  }

  int _intFromDb(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  List<Map<String, dynamic>> get filteredList {
    return _historyList.where((item) {
      final title = (item['title'] ?? '').toString().toLowerCase();
      final product = (item['product_name'] ?? '').toString().toLowerCase();
      return title.contains(_searchQuery) || product.contains(_searchQuery);
    }).toList();
  }

  List<String> get availableMonths {
    final grouped = groupBy(
      filteredList,
      (Map<String, dynamic> item) =>
          DateFormat('LLLL yyyy', 'th_TH').format(DateTime.parse(item['datetime'])),
    );
    return grouped.keys.toList();
  }

  List<dynamic> get displayList {
    final groupedData = groupBy(
      filteredList,
      (Map<String, dynamic> item) =>
          DateFormat('LLLL yyyy', 'th_TH').format(DateTime.parse(item['datetime'])),
    );

    final List<dynamic> result = [];
    if (_selectedMonth == null) {
      groupedData.forEach((_, items) {
        result.addAll(items);
      });
      result.sort((a, b) {
        final dateA = DateTime.parse(a['datetime']);
        final dateB = DateTime.parse(b['datetime']);
        return dateB.compareTo(dateA);
      });
      return result;
    }

    if (groupedData.containsKey(_selectedMonth)) {
      result.add(_selectedMonth!);
      result.addAll(groupedData[_selectedMonth]!);
    }
    return result;
  }
}
