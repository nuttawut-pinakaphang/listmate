import 'package:flutter/foundation.dart';
import 'package:listmate/models/discount_model.dart';
import 'package:listmate/repositories/history_repository.dart';
import 'package:listmate/repositories/item_repository.dart';
import 'package:listmate/repositories/promotion_repository.dart';
import 'package:listmate/widget/calculator.dart';

class HistoryDetailViewModel extends ChangeNotifier {
  HistoryDetailViewModel({
    ItemRepository? itemRepository,
    PromotionRepository? promotionRepository,
    HistoryRepository? historyRepository,
  }) : _itemRepository = itemRepository ?? ItemRepository(),
       _promotionRepository = promotionRepository ?? PromotionRepository(),
       _historyRepository = historyRepository ?? HistoryRepository();

  final ItemRepository _itemRepository;
  final PromotionRepository _promotionRepository;
  final HistoryRepository _historyRepository;

  List<Discount> discounts = [];
  List<Map<String, dynamic>> items = [];
  List<Map<String, dynamic>> filteredItems = [];
  List<Map<String, dynamic>> promotionGroups = [];
  List<Map<String, dynamic>> promoItemDetails = [];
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
      _itemRepository.getItemsForHistory(historyId),
      _historyRepository.getDiscountsForHistory(historyId),
      titleId != null
          ? _promotionRepository.getPromotionGroups(titleId)
          : Future.value([]),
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
    final rawPromoDetails = result['promoDetails'] as List;
    final newPromoItemDetails = rawPromoDetails
        .map((d) => Map<String, dynamic>.from(d as Map))
        .toList();

    final newDiscounts =
        newPromoItemDetails.map((d) {
          return Discount(
            description: d['name'] ?? 'ส่วนลดโปรโมชัน',
            amount: (d['discount'] as num).toDouble(),
          );
        }).toList();

    totalBeforeDiscount = newTotalBefore;
    totalDiscount = newTotalDiscount;
    discounts = newDiscounts;
    promoItemDetails = newPromoItemDetails;
    notifyListeners();
  }

  Future<void> deleteItem({
    required int itemId,
    required int historyId,
    required int? titleId,
  }) async {
    await _itemRepository.deleteItem(itemId);
    await refresh(historyId: historyId, titleId: titleId);
  }

  Future<void> toggleCheckout({
    required int itemId,
    required bool isCheckedOut,
    required int historyId,
    required int? titleId,
  }) async {
    await _itemRepository.updateItemCheckoutStatus(itemId, !isCheckedOut);
    await refresh(historyId: historyId, titleId: titleId);
  }

  Future<void> updateItemQuantity({
    required int itemId,
    required int newQuantity,
  }) async {
    await _itemRepository.updateItemQuantity(itemId, newQuantity);
    final idx = items.indexWhere((m) => m['item_id'] == itemId);
    if (idx >= 0) {
      items[idx] = Map<String, dynamic>.from(items[idx])
        ..['quantity'] = newQuantity;
    }
    applySearch(searchQuery);
    recalculateTotals();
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

    await _historyRepository.updateHistoryAndDiscounts(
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
    return _itemRepository.getItemsByPromoGroup(
      promoGroupId,
      historyId: historyId,
      excludeItemId: excludeItemId,
    );
  }
}
