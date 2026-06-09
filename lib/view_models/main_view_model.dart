import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:listmate/models/discount_model.dart';
import 'package:listmate/repositories/history_repository.dart';
import 'package:listmate/repositories/item_repository.dart';
import 'package:listmate/repositories/promotion_repository.dart';
import 'package:listmate/repositories/title_repository.dart';
import 'package:listmate/widget/calculator.dart';

class MainViewModel extends ChangeNotifier {
  MainViewModel({
    TitleRepository? titleRepository,
    ItemRepository? itemRepository,
    PromotionRepository? promotionRepository,
    HistoryRepository? historyRepository,
  }) : _titleRepository = titleRepository ?? TitleRepository(),
       _itemRepository = itemRepository ?? ItemRepository(),
       _promotionRepository = promotionRepository ?? PromotionRepository(),
       _historyRepository = historyRepository ?? HistoryRepository();

  final TitleRepository _titleRepository;
  final ItemRepository _itemRepository;
  final PromotionRepository _promotionRepository;
  final HistoryRepository _historyRepository;

  bool canSaveList(int? currentListId) => currentListId != null;

  Future<Map<String, dynamic>> loadHistoryToActiveTitle(int historyId) =>
      _historyRepository.loadHistoryToActiveTitle(historyId);

  Future<void> discardActiveTitleState(int titleId) =>
      _historyRepository.discardActiveTitleState(titleId);

  Future<void> finalizePendingHistory(int titleId) =>
      _historyRepository.finalizePendingHistory(titleId);

  String generateDefaultListTitle() {
    final now = DateTime.now();
    final thaiDate = DateFormat("d/M/yyyy - HH:mm", "th_TH").format(now);
    return "วันที่ $thaiDate";
  }

  Map<String, dynamic> calculateSummary({
    required List<Map<String, dynamic>> items,
    required List<int> quantities,
    required List<Map<String, dynamic>> promotions,
  }) {
    final List<Map<String, dynamic>> currentItemsWithQuantities = [];
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final quantity = quantities[i];
      if (quantity > 0) {
        final currentItem = Map<String, dynamic>.from(item);
        currentItem['quantity'] = quantity;
        currentItemsWithQuantities.add(currentItem);
      }
    }

    if (currentItemsWithQuantities.isEmpty) {
      return {
        'totalBefore': 0.0,
        'totalDiscount': 0.0,
        'netTotal': 0.0,
        'promoItemDetails': <Map<String, dynamic>>[],
      };
    }

    final result = calculateTotals(currentItemsWithQuantities, promotions);
    final promoItemDetails =
        (result['promoDetails'] as List)
            .map(
              (d) => {
                'name': d['name'] ?? 'ส่วนลดโปรโมชัน',
                'display_name': d['display_name'] ?? '',
                'promotion_name': d['promotion_name'] ?? '',
                'discount': d['discount'],
                'no_bullet': d['no_bullet'] ?? false,
                'show_in_header': d['show_in_header'] ?? false,
              },
            )
            .toList();

    return {
      'totalBefore': result['total'] as double,
      'totalDiscount': result['discount'] as double,
      'netTotal': result['netTotal'] as double,
      'promoItemDetails': promoItemDetails,
    };
  }

  List<Discount> buildDiscountList(List<Map<String, dynamic>> promoItemDetails) {
    return promoItemDetails
        .map(
          (d) => Discount(
            description: d['name'],
            amount: (d['discount'] as num).toDouble(),
          ),
        )
        .toList();
  }

  Map<String, dynamic> clearedListState() {
    return {
      'items': <Map<String, dynamic>>[],
      'isLoading': false,
      'promoItemDetails': <Map<String, dynamic>>[],
    };
  }

  Future<int> ensureListExists({
    required int? currentListId,
    required String titleText,
  }) async {
    if (currentListId != null) return currentListId;
    return _titleRepository.createNewTitle(titleText.trim());
  }

  Future<Map<String, dynamic>> loadListData({
    required int listId,
  }) async {
    final results = await Future.wait([
      _itemRepository.getAllDataByTitleId(listId),
      _promotionRepository.getPromotions(listId),
    ]);

    return {
      'items': results[0],
      'promotions': results[1],
    };
  }

  Future<String?> resolveFinalTitle({
    required String currentTitle,
    required Future<String?> Function(String currentTitle) onDuplicateTitle,
  }) async {
    final title = currentTitle.trim();
    final titleExists = await _titleRepository.historyTitleExists(title);
    if (!titleExists) return title;

    final newTitle = await onDuplicateTitle(title);
    if (newTitle == null) return null;

    await _titleRepository.updateTitleText(title, newTitle);
    return newTitle;
  }

  Future<String> findNextAvailableTitle(String title) {
    return _titleRepository.findNextAvailableTitle(title);
  }

  Future<void> syncPendingHistorySnapshot({
    required int titleId,
    required String titleText,
    required double totalBefore,
    required double totalDiscount,
    required List<Map<String, dynamic>> promoItemDetails,
  }) async {
    await _titleRepository.updateTitleTextById(titleId, titleText);
    final discountList = buildDiscountList(promoItemDetails);
    await _historyRepository.upsertPendingHistorySnapshot(
      titleId: titleId,
      titleText: titleText,
      totalBefore: totalBefore,
      totalDiscount: totalDiscount,
      discounts: discountList,
    );
  }

  Future<void> persistHistorySnapshot({
    required int titleId,
    required String titleText,
    required double totalBefore,
    required double totalDiscount,
    required List<Map<String, dynamic>> promoItemDetails,
  }) async {
    await _titleRepository.updateTitleTextById(titleId, titleText);
    final discountList = buildDiscountList(promoItemDetails);
    await _historyRepository.upsertPendingHistorySnapshot(
      titleId: titleId,
      titleText: titleText,
      totalBefore: totalBefore,
      totalDiscount: totalDiscount,
      discounts: discountList,
    );
    await _historyRepository.finalizePendingHistory(titleId);
  }

  Future<Map<String, dynamic>?> getTitleById(int titleId) =>
      _titleRepository.getTitleById(titleId);

  Future<void> toggleCheckout({
    required int itemId,
    required bool isCheckedOut,
  }) {
    return _itemRepository.updateItemCheckoutStatus(itemId, !isCheckedOut);
  }

  Future<void> updateItemQuantity({
    required int itemId,
    required int newQuantity,
  }) async {
    await _itemRepository.updateItemQuantity(itemId, newQuantity);
  }

  Future<void> deleteItem({
    required int itemId,
  }) {
    return _itemRepository.deleteItem(itemId);
  }

  Future<List<Map<String, dynamic>>> getPromotionItems({
    required String? promotionId,
    required int excludeItemId,
  }) async {
    if (promotionId == null) return [];
    return _itemRepository.getItemsByPromotion(
      promotionId,
      excludeItemId: excludeItemId,
    );
  }
}
