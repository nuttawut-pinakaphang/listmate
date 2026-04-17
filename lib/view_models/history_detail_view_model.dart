import 'package:flutter/foundation.dart';
import 'package:listmate/models/discount_model.dart';
import 'package:listmate/repositories/list_repository.dart';
import 'package:listmate/widget/calculator.dart';

class HistoryDetailViewModel extends ChangeNotifier {
  HistoryDetailViewModel({ListRepository? repository})
    : _repository = repository ?? ListRepository();

  final ListRepository _repository;

  List<Discount> discounts = [];
  List<Map<String, dynamic>> items = [];
  List<Map<String, dynamic>> filteredItems = [];
  List<Map<String, dynamic>> promotionGroups = [];
  bool isLoading = true;
  double totalBeforeDiscount = 0.0;
  double totalDiscount = 0.0;
  String searchQuery = '';

  Future<void> refresh({
    required int historyId,
    required int? titleId,
  }) async {
    isLoading = true;
    notifyListeners();
    final results = await Future.wait([
      _repository.getItemsForHistory(historyId),
      _repository.getDiscountsForHistory(historyId),
      titleId != null ? _repository.getPromotionGroups(titleId) : Future.value([]),
    ]);
    items = results[0] as List<Map<String, dynamic>>;
    discounts = results[1] as List<Discount>;
    promotionGroups = results[2] as List<Map<String, dynamic>>;
    applySearch(searchQuery);
    recalculateTotals();
    isLoading = false;
    notifyListeners();
  }

  void applySearch(String query) {
    searchQuery = query.toLowerCase();
    filteredItems =
        items.where((item) {
          final itemName = item['name'].toString().toLowerCase();
          return itemName.contains(searchQuery);
        }).toList();
    notifyListeners();
  }

  void recalculateTotals() {
    final result = calculateTotals(items, promotionGroups);
    final newTotalBefore = result['total'] as double;
    final newTotalDiscount = result['discount'] as double;
    final newPromoDetails =
        (result['promoDetails'] as List)
            .map((d) => {'name': d['name'], 'discount': d['discount']})
            .toList();

    final newDiscounts =
        newPromoDetails.map((d) {
          return Discount(
            description: d['name'] ?? 'ส่วนลดโปรโมชัน',
            amount: (d['discount'] as num).toDouble(),
          );
        }).toList();

    totalBeforeDiscount = newTotalBefore;
    totalDiscount = newTotalDiscount;
    discounts = newDiscounts;
    notifyListeners();
  }

  Future<void> deleteItem({
    required int itemId,
    required int historyId,
    required int? titleId,
  }) async {
    await _repository.deleteItem(itemId);
    await refresh(historyId: historyId, titleId: titleId);
  }

  Future<void> toggleCheckout({
    required int itemId,
    required bool isCheckedOut,
    required int historyId,
    required int? titleId,
  }) async {
    await _repository.updateItemCheckoutStatus(itemId, !isCheckedOut);
    await refresh(historyId: historyId, titleId: titleId);
  }

  Future<void> recalculateAndSave({
    required int historyId,
  }) async {
    final result = calculateTotals(items, promotionGroups);
    final newTotalBefore = result['total'] as double;
    final newTotalDiscount = result['discount'] as double;
    final newPromoDetails =
        (result['promoDetails'] as List)
            .map((d) => {'name': d['name'], 'discount': d['discount']})
            .toList();

    final newDiscounts =
        newPromoDetails.map((d) {
          return Discount(
            description: d['name'] ?? 'ส่วนลดโปรโมชัน',
            amount: (d['discount'] as num).toDouble(),
          );
        }).toList();

    await _repository.updateHistoryAndDiscounts(
      historyId: historyId,
      totalBefore: newTotalBefore,
      totalDiscount: newTotalDiscount,
      newDiscounts: newDiscounts,
    );
  }

  Future<List<Map<String, dynamic>>> getPromoGroupItems({
    required String? promoGroupId,
    required int historyId,
    required int excludeItemId,
  }) async {
    if (promoGroupId == null) return [];
    return _repository.getItemsByPromoGroup(
      promoGroupId,
      historyId: historyId,
      excludeItemId: excludeItemId,
    );
  }
}
