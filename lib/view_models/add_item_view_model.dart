import 'package:listmate/repositories/item_repository.dart';
import 'package:listmate/repositories/promotion_repository.dart';

class AddItemViewModel {
  AddItemViewModel({
    ItemRepository? itemRepository,
    PromotionRepository? promotionRepository,
  }) : _itemRepository = itemRepository ?? ItemRepository(),
       _promotionRepository = promotionRepository ?? PromotionRepository();

  final ItemRepository _itemRepository;
  final PromotionRepository _promotionRepository;
  bool isHistoryMode = false;

  void initialize({required bool hasHistoryId}) {
    isHistoryMode = hasHistoryId;
  }

  String nextSuffixedName(String baseName, Set<String> existingNames) {
    int suffix = 2;
    String nextName = '$baseName($suffix)';
    while (existingNames.contains(nextName)) {
      suffix++;
      nextName = '$baseName($suffix)';
    }
    return nextName;
  }

  Future<Map<String, dynamic>?> findItemByBarcode({
    required String barcode,
    required bool isHistoryMode,
    required int? historyId,
    required int? titleId,
  }) async {
    if (isHistoryMode) {
      return _itemRepository.getItemByBarcodeAndHistoryId(barcode, historyId!);
    }
    return _itemRepository.getItemByBarcodeAndTitleId(barcode, titleId!);
  }

  Future<Map<String, dynamic>?> findLatestItemTemplateByBarcode(
    String barcode,
  ) {
    return _itemRepository.getLatestItemTemplateByBarcode(barcode);
  }

  bool isSameEditingItem({
    required bool isEditing,
    required Map<String, dynamic>? itemInDb,
    required int? currentItemId,
  }) {
    if (!isEditing || itemInDb == null || currentItemId == null) return false;
    return itemInDb['item_id'] == currentItemId;
  }

  Future<bool> itemNameExists({
    required bool isHistoryMode,
    required String itemName,
    required int? historyId,
    required int? titleId,
    required int? excludeItemId,
  }) async {
    if (isHistoryMode) {
      return _itemRepository.itemExistsWithNameInHistory(
        itemName,
        historyId!,
        excludeItemId: excludeItemId,
      );
    }
    return _itemRepository.itemExistsWithNameInTitle(
      itemName,
      titleId!,
      excludeItemId: excludeItemId,
    );
  }

  Future<Set<String>> loadAllItemNames({
    required bool isHistoryMode,
    required int id,
  }) async {
    final names =
        isHistoryMode
            ? await _itemRepository.getAllItemNamesInHistory(id)
            : await _itemRepository.getAllItemNamesInTitle(id);
    return names.toSet();
  }

  Map<String, dynamic> buildMainItemData({
    required String barcode,
    required String name,
    required String priceText,
    required String quantityText,
  }) {
    return {
      'barcode': barcode.trim(),
      'name': name.trim(),
      'price': double.tryParse(priceText.trim()) ?? 0.0,
      'quantity': int.tryParse(quantityText.trim()) ?? 1,
      'promotion': 0,
      'promotion_id': null,
      'promotion_name': null,
      'promo_type': null,
    };
  }

  Future<void> unlinkItemFromPromotion(int itemId) async {
    await _itemRepository.updateItemPromotion(
      itemId,
      promotion: 0,
      promotionId: null,
    );
  }

  Future<void> clearOldPromotionItems({
    required Map<String, dynamic> originalItem,
    required bool isHistoryMode,
  }) async {
    final String? oldPromotionId = originalItem['promotion_id'] as String?;
    if (oldPromotionId == null) return;

    final oldPromoItems = await _itemRepository.getItemsByPromotion(
      oldPromotionId,
      listId: isHistoryMode ? null : originalItem['title_id'],
      historyId: isHistoryMode ? originalItem['history_id'] : null,
      excludeItemId: originalItem['item_id'],
    );
    for (final oldItem in oldPromoItems) {
      await _itemRepository.deleteItem(oldItem['item_id']);
    }
  }

  Future<String> nextPromotionName({
    required String baseName,
    required int listId,
  }) {
    return _promotionRepository.getNextAvailablePromotionName(baseName, listId);
  }

  Map<String, dynamic> mapItemToPromotion({
    required Map<String, dynamic> sourceItem,
    required String promotionId,
    required String promotionName,
    required String promotionType,
  }) {
    final updatedItemData = Map<String, dynamic>.from(sourceItem);
    updatedItemData['promotion'] = 1;
    updatedItemData['promotion_id'] = promotionId;
    updatedItemData['promotion_name'] = promotionName;
    updatedItemData['promo_type'] = promotionType;
    updatedItemData.remove('title');
    return updatedItemData;
  }

  Future<void> saveItem({
    required bool isEditing,
    required Map<String, dynamic> mainItemData,
    required Map<String, dynamic>? originalItem,
    required bool isHistoryMode,
    required int? titleId,
    required int? historyId,
  }) async {
    if (isEditing && originalItem != null) {
      await _itemRepository.updateItem(originalItem['item_id'], mainItemData);
      return;
    }

    final completeItemData = {
      ...mainItemData,
      'title_id': titleId,
      'history_id': historyId,
    };
    await _itemRepository.insertItem(completeItemData);
  }

  Future<void> moveItemToPromotion({
    required int itemId,
    required int listId,
    required String newPromotionId,
    required String newPromotionName,
    required String newPromotionType,
    required Map<String, dynamic> sourceItem,
  }) async {
    await _promotionRepository.createOrUpdatePromotion(
      promotionId: newPromotionId,
      listId: listId,
      name: newPromotionName,
      type: newPromotionType,
    );
    final updatedItemData = mapItemToPromotion(
      sourceItem: sourceItem,
      promotionId: newPromotionId,
      promotionName: newPromotionName,
      promotionType: newPromotionType,
    );
    await _itemRepository.updateItem(itemId, updatedItemData);
  }
}
