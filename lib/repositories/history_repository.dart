import 'package:listmate/models/discount_model.dart';
import 'package:listmate/services/database_helper.dart';

class HistoryRepository {
  HistoryRepository({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  final DBHelper _dbHelper;

  Future<List<Map<String, dynamic>>> getAllHistoryRecords() =>
      _dbHelper.getAllHistoryRecords();
  Future<void> deleteHistory(int historyId) => _dbHelper.deleteHistory(historyId);

  Future<void> saveCurrentListToHistory({
    required int titleId,
    required String titleText,
    required double totalBefore,
    required double totalDiscount,
    required List<Discount> discounts,
  }) {
    return _dbHelper.saveCurrentListToHistory(
      titleId: titleId,
      titleText: titleText,
      totalBefore: totalBefore,
      totalDiscount: totalDiscount,
      discounts: discounts,
    );
  }

  Future<void> upsertPendingHistorySnapshot({
    required int titleId,
    required String titleText,
    required double totalBefore,
    required double totalDiscount,
    required List<Discount> discounts,
  }) {
    return _dbHelper.upsertPendingHistorySnapshot(
      titleId: titleId,
      titleText: titleText,
      totalBefore: totalBefore,
      totalDiscount: totalDiscount,
      discounts: discounts,
    );
  }

  Future<void> finalizePendingHistory(int titleId) =>
      _dbHelper.finalizePendingHistory(titleId);

  Future<Map<String, dynamic>?> getHistoryById(int historyId) =>
      _dbHelper.getHistoryById(historyId);

  Future<List<Discount>> getDiscountsForHistory(int historyId) =>
      _dbHelper.getDiscountsForHistory(historyId);

  Future<void> updateHistoryTitle({
    required int historyId,
    required String newTitle,
  }) => _dbHelper.updateHistoryTitle(historyId: historyId, newTitle: newTitle);

  Future<void> duplicateHistory(int historyId) =>
      _dbHelper.duplicateHistory(historyId);

  Future<Map<String, dynamic>> loadHistoryToActiveTitle(int historyId) =>
      _dbHelper.loadHistoryToActiveTitle(historyId);

  Future<void> discardActiveTitleState(int titleId) =>
      _dbHelper.discardActiveTitleState(titleId);

  Future<void> updateHistoryAndDiscounts({
    required int historyId,
    required double totalBefore,
    required double totalDiscount,
    required List<Discount> newDiscounts,
  }) =>
      _dbHelper.updateHistoryAndDiscounts(
        historyId: historyId,
        totalBefore: totalBefore,
        totalDiscount: totalDiscount,
        newDiscounts: newDiscounts,
      );
}
