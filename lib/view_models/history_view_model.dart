import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:collection/collection.dart';
import 'package:listmate/repositories/history_repository.dart';

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel({HistoryRepository? historyRepository})
    : _historyRepository = historyRepository ?? HistoryRepository();

  final HistoryRepository _historyRepository;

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

  Future<void> deleteHistory(int historyId) async {
    await _historyRepository.deleteHistory(historyId);
    await loadHistory();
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
