import 'package:flutter/foundation.dart';
import 'package:listmate/repositories/item_repository.dart';
import 'package:listmate/repositories/promotion_repository.dart';

class AddItemViewModel extends ChangeNotifier {
  AddItemViewModel({
    ItemRepository? itemRepository,
    PromotionRepository? promotionRepository,
  }) : _itemRepository = itemRepository ?? ItemRepository(),
       _promotionRepository = promotionRepository ?? PromotionRepository();

  final ItemRepository _itemRepository;
  final PromotionRepository _promotionRepository;
  bool isHistoryMode = false;
  bool isInputUnlocked = false;
  bool manualVoiceOverride = false;

  void initialize({
    required bool hasHistoryId,
    required bool isEditing,
    required bool hasInitialData,
  }) {
    isHistoryMode = hasHistoryId;
    isInputUnlocked = isEditing || hasInitialData;
    notifyListeners();
  }

  void updateInputLockState({
    required bool hasBarcode,
    required bool isEditing,
  }) {
    if (hasBarcode) {
      manualVoiceOverride = false;
    }
    isInputUnlocked = isEditing || hasBarcode || manualVoiceOverride;
    notifyListeners();
  }

  void enableManualVoiceOverride({required bool isEditing}) {
    manualVoiceOverride = true;
    isInputUnlocked = isEditing || manualVoiceOverride;
    notifyListeners();
  }

  void resetForClear({required bool isEditing}) {
    manualVoiceOverride = false;
    isInputUnlocked = isEditing;
    notifyListeners();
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
      'promo_group_id': null,
      'promo_group_name': null,
      'promo_type': null,
    };
  }

  Future<void> clearOldPromoGroupItems({
    required Map<String, dynamic> originalItem,
    required bool isHistoryMode,
  }) async {
    final String? oldPromoGroupId = originalItem['promo_group_id'] as String?;
    if (oldPromoGroupId == null) return;

    final oldPromoGroupItems = await _itemRepository.getItemsByPromoGroup(
      oldPromoGroupId,
      listId: isHistoryMode ? null : originalItem['title_id'],
      historyId: isHistoryMode ? originalItem['history_id'] : null,
      excludeItemId: originalItem['item_id'],
    );
    for (final oldItem in oldPromoGroupItems) {
      await _itemRepository.deleteItem(oldItem['item_id']);
    }
  }

  Future<String> nextPromoGroupName({
    required String baseName,
    required int listId,
  }) {
    return _promotionRepository.getNextAvailablePromoGroupName(baseName, listId);
  }

  Map<String, dynamic> mapItemToPromoGroup({
    required Map<String, dynamic> sourceItem,
    required String groupId,
    required String groupName,
    required String groupType,
  }) {
    final updatedItemData = Map<String, dynamic>.from(sourceItem);
    updatedItemData['promotion'] = 1;
    updatedItemData['promo_group_id'] = groupId;
    updatedItemData['promo_group_name'] = groupName;
    updatedItemData['promo_type'] = groupType;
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
      await clearOldPromoGroupItems(
        originalItem: originalItem,
        isHistoryMode: isHistoryMode,
      );
      return;
    }

    final completeItemData = {
      ...mainItemData,
      'title_id': titleId,
      'history_id': historyId,
    };
    await _itemRepository.insertItem(completeItemData);
  }

  Future<void> moveItemToPromotionGroup({
    required int itemId,
    required int listId,
    required String newGroupId,
    required String newGroupName,
    required String newGroupType,
    required Map<String, dynamic> sourceItem,
  }) async {
    await _promotionRepository.createOrUpdatePromotionGroup(
      groupId: newGroupId,
      listId: listId,
      name: newGroupName,
      type: newGroupType,
    );
    final updatedItemData = mapItemToPromoGroup(
      sourceItem: sourceItem,
      groupId: newGroupId,
      groupName: newGroupName,
      groupType: newGroupType,
    );
    await _itemRepository.updateItem(itemId, updatedItemData);
  }
}
