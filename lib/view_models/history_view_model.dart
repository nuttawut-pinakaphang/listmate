import 'package:flutter/material.dart';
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
  DateTimeRange? _dateRange;
  String _sortOption = 'ล่าสุด';
  bool _isLoading = true;

  List<Map<String, dynamic>> get historyList => _historyList;
  String get searchQuery => _searchQuery;
  DateTimeRange? get dateRange => _dateRange;
  String get sortOption => _sortOption;
  bool get isLoading => _isLoading;

  static const List<String> sortOptions = ['ล่าสุด', 'เก่าสุด', 'ตามชื่อ'];

  void setSearchQuery(String query) {
    _searchQuery = query.toLowerCase();
    notifyListeners();
  }

  void setDateRange(DateTimeRange? range) {
    _dateRange = range;
    notifyListeners();
  }

  void setSortOption(String option) {
    _sortOption = option;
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

  Future<void> duplicateHistory(int historyId) async {
    await _historyRepository.duplicateHistory(historyId);
    await loadHistory();
  }

  Future<Map<String, dynamic>> loadHistoryToActiveTitle(int historyId) =>
      _historyRepository.loadHistoryToActiveTitle(historyId);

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
      final matchesSearch =
          title.contains(_searchQuery) || product.contains(_searchQuery);

      if (!matchesSearch) return false;

      if (_dateRange != null) {
        final dt = DateTime.parse(item['datetime']);
        final start = DateTime(
            _dateRange!.start.year, _dateRange!.start.month, _dateRange!.start.day);
        final end = DateTime(
            _dateRange!.end.year, _dateRange!.end.month, _dateRange!.end.day, 23, 59, 59);
        if (dt.isBefore(start) || dt.isAfter(end)) return false;
      }

      return true;
    }).toList();
  }

  List<dynamic> get displayList {
    final list = List<Map<String, dynamic>>.from(filteredList);
    switch (_sortOption) {
      case 'เก่าสุด':
        list.sort((a, b) => DateTime.parse(a['datetime']).compareTo(DateTime.parse(b['datetime'])));
      case 'ตามชื่อ':
        list.sort((a, b) => (a['title'] ?? '').toString().compareTo((b['title'] ?? '').toString()));
      default:
        list.sort((a, b) => DateTime.parse(b['datetime']).compareTo(DateTime.parse(a['datetime'])));
    }
    return list;
  }
}
