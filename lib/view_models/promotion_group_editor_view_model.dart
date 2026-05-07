import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:listmate/models/promotion_condition_draft.dart';
import 'package:listmate/repositories/item_repository.dart';
import 'package:listmate/repositories/promotion_repository.dart';
import 'package:listmate/services/promotion_condition_codec_service.dart';
import 'package:listmate/services/promotion_display_name_service.dart';

/// Per-item catalog promo (Items.promo_id) is incompatible with group membership.
void _clearSingleItemPromoFromDraft(Map<String, dynamic> item) {
  item.remove('item_promo_id');
  item.remove('item_condition_value');
  item.remove('item_promo_display_name');
  item['promo_id'] = null;
  item['condition_value'] = null;
  item['promo_display_name'] = null;
}

class SavePromotionGroupResult {
  final bool success;
  final String? errorTitle;
  final String? errorMessage;

  const SavePromotionGroupResult.success()
    : success = true,
      errorTitle = null,
      errorMessage = null;

  const SavePromotionGroupResult.error(this.errorTitle, this.errorMessage)
    : success = false;
}

class PromotionGroupEditorViewModel extends ChangeNotifier {
  PromotionGroupEditorViewModel({
    ItemRepository? itemRepository,
    PromotionRepository? promotionRepository,
  }) : _itemRepository = itemRepository ?? ItemRepository(),
       _promotionRepository = promotionRepository ?? PromotionRepository();

  final ItemRepository _itemRepository;
  final PromotionRepository _promotionRepository;
  List<Map<String, dynamic>> itemsInGroup = [];
  bool isGroupNameEmpty = true;
  bool hasChanges = false;
  bool isInputUnlocked = false;
  bool isHistoryMode = false;
  bool isLoading = false;

  late String promoGroupId;
  int? selectedPromoTypeId;
  int? selectedCatalogPromoId;
  int? autoEditItemId;

  List<Map<String, dynamic>> promotionTypes = [];
  List<Map<String, dynamic>> availablePromotions = [];
  String existingConditionValue = '';

  PromotionConditionDraft? decodeExistingConditionDraft({
    required int promoId,
  }) {
    final raw = existingConditionValue.trim();
    if (raw.isEmpty) return null;
    return PromotionConditionCodecService.decode(promoId: promoId, raw: raw);
  }

  String? buildConditionValueForSave({
    required int promoId,
    required PromotionConditionDraft draft,
  }) {
    return PromotionConditionCodecService.encode(
      promoId: promoId,
      draft: draft,
    );
  }

  void initialize({
    required bool isEditing,
    required String? editGroupId,
    required String? editGroupType,
    required int? historyId,
    required int? itemIdToAutoEdit,
  }) {
    isHistoryMode = historyId != null;
    autoEditItemId = itemIdToAutoEdit;
    itemsInGroup = [];
    promotionTypes = [];
    availablePromotions = [];
    selectedCatalogPromoId = null;
    existingConditionValue = '';

    if (isEditing && editGroupId != null) {
      promoGroupId = editGroupId;
      // ประเภทตั้งจาก loadPromotionCatalog(initialTypeName: …) หลังโหลดตาราง
      selectedPromoTypeId = null;
    } else {
      promoGroupId = DateTime.now().millisecondsSinceEpoch.toString();
      selectedPromoTypeId = null;
    }
    updateInputLockState();
    notifyListeners();
  }

  Future<void> loadPromotionCatalog({
    String? promoGroupIdIfEditing,
    String? initialTypeName,
  }) async {
    promotionTypes = await _promotionRepository.getAllPromotionTypes();

    final typeName = (initialTypeName ?? '').trim();
    if (typeName.isNotEmpty) {
      selectedPromoTypeId = _findPromoTypeIdByName(typeName);
      await _reloadPromotionsForSelectedType();
      if (promoGroupIdIfEditing != null) {
        final pid = await _promotionRepository.getPromoIdForPromotionGroup(
          promoGroupIdIfEditing,
        );
        if (pid != null &&
            availablePromotions.any((p) => p['promo_id'] == pid)) {
          selectedCatalogPromoId = pid;
        }
        final group = await _promotionRepository.getPromotionGroupById(
          promoGroupIdIfEditing,
        );
        existingConditionValue = group?['condition_value']?.toString() ?? '';
      }
    } else {
      availablePromotions = [];
    }

    updateInputLockState();
    notifyListeners();
  }

  Future<void> setPromoTypeAndLoadPromotions(int? promoTypeId) async {
    selectedPromoTypeId = promoTypeId;
    selectedCatalogPromoId = null;
    await _reloadPromotionsForSelectedType();
    hasChanges = true;
    updateInputLockState();
    notifyListeners();
  }

  Future<void> _reloadPromotionsForSelectedType() async {
    final promoTypeId = selectedPromoTypeId;
    if (promoTypeId == null) {
      availablePromotions = [];
      return;
    }
    final promotions = await _promotionRepository.getPromotionsByTypeId(
      promoTypeId,
    );
    availablePromotions = promotions.where((p) {
      final promoId = p['promo_id'] as int? ?? 0;
      final rowTypeId = p['promo_type_id'] as int? ?? promoTypeId;

      // type 4 = group only
      if (rowTypeId == 4) return true;

      // type 20-40 = ใช้ได้ทั้งเดี่ยวและกลุ่ม
      if (rowTypeId >= 20 && rowTypeId <= 40) return true;

      // type 1-3 = แยกเดี่ยว/กลุ่มด้วยเลขหลักแรกของ promo_id
      if (rowTypeId >= 1 && rowTypeId <= 3) {
        return _firstDigitOfPromoId(promoId) == 2;
      }

      // fallback เดิม
      final isLegacyGroupPromo = promoId >= 500 && promoId <= 999;
      final isNewGroupPromo = promoId >= 2000 && promoId <= 3999;
      return isLegacyGroupPromo || isNewGroupPromo;
    }).toList();
  }

  int _firstDigitOfPromoId(int promoId) {
    final text = promoId.abs().toString();
    if (text.isEmpty) return 0;
    return int.tryParse(text[0]) ?? 0;
  }

  int? _findPromoTypeIdByName(String typeName) {
    for (final row in promotionTypes) {
      final name = (row['promo_type_name'] as String?)?.trim() ?? '';
      if (name == typeName) {
        return row['promo_type_id'] as int?;
      }
    }
    return null;
  }

  String? _selectedPromoTypeName() {
    final promoTypeId = selectedPromoTypeId;
    if (promoTypeId == null) return null;
    for (final row in promotionTypes) {
      if (row['promo_type_id'] == promoTypeId) {
        return row['promo_type_name'] as String?;
      }
    }
    return null;
  }

  void setCatalogPromoId(int? promoId) {
    selectedCatalogPromoId = promoId;
    hasChanges = true;
    updateInputLockState();
    notifyListeners();
  }

  void updateGroupNameState(String groupName) {
    final bool empty = groupName.trim().isEmpty;
    isGroupNameEmpty = empty;
    hasChanges = true;
    updateInputLockState();
    notifyListeners();
  }

  void updateInputLockState() {
    final typeOk = !isGroupNameEmpty && selectedPromoTypeId != null;
    final promoOk =
        availablePromotions.isEmpty || selectedCatalogPromoId != null;
    isInputUnlocked = typeOk && promoOk;
  }

  Future<void> loadItemsFromDb({
    required int listId,
    required int? historyId,
  }) async {
    isLoading = true;
    notifyListeners();
    List<Map<String, dynamic>> itemsFromDb;
    if (isHistoryMode) {
      itemsFromDb = await _itemRepository.getItemsByPromoGroup(
        promoGroupId,
        historyId: historyId,
      );
    } else {
      itemsFromDb = await _itemRepository.getItemsByPromoGroup(
        promoGroupId,
        listId: listId,
      );
    }
    itemsInGroup = itemsFromDb
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    isLoading = false;
    notifyListeners();
  }

  Map<String, dynamic>? consumeAutoEditItem() {
    if (autoEditItemId == null) return null;
    final item = itemsInGroup.firstWhere(
      (it) => it['item_id'] == autoEditItemId,
      orElse: () => <String, dynamic>{},
    );
    autoEditItemId = null;
    return item.isEmpty ? null : item;
  }

  void removeItemById(dynamic itemId) {
    itemsInGroup.removeWhere((item) => item['item_id'] == itemId);
    hasChanges = true;
    notifyListeners();
  }

  void updateItemQuantity(dynamic itemId, int quantity) {
    if (quantity <= 0) return;
    final index = itemsInGroup.indexWhere((item) => item['item_id'] == itemId);
    if (index == -1) return;
    final updatedItem = Map<String, dynamic>.from(itemsInGroup[index]);
    updatedItem['quantity'] = quantity;
    itemsInGroup[index] = updatedItem;
    hasChanges = true;
    notifyListeners();
  }

  int _promotionFlag(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 0;
    if (raw is bool) return raw ? 1 : 0;
    return 0;
  }

  Future<List<Map<String, dynamic>>> loadSelectableItemsForGroup({
    required int listId,
    required int? historyId,
  }) async {
    final rows = isHistoryMode
        ? await _itemRepository.getItemsForHistory(historyId!)
        : await _itemRepository.getAllDataByTitleId(listId);

    final result = <Map<String, dynamic>>[];
    for (final row in rows) {
      final item = Map<String, dynamic>.from(row);
      final promo = _promotionFlag(item['promotion']);
      final mappedGroupId = (item['promo_group_id'] ?? '').toString();
      // Allow selecting items that are non-promo, or already in this group.
      if (promo == 0 ||
          mappedGroupId.isEmpty ||
          mappedGroupId == promoGroupId) {
        result.add(item);
      }
    }
    return result;
  }

  void replaceItemsInGroup({
    required List<Map<String, dynamic>> selectedItems,
    required int listId,
    required int? historyId,
    required String promoGroupName,
  }) {
    final selectedPromoTypeName = _selectedPromoTypeName();
    itemsInGroup = selectedItems.map((item) {
      final mapped = Map<String, dynamic>.from(item);
      _clearSingleItemPromoFromDraft(mapped);
      mapped['title_id'] = listId;
      mapped['history_id'] = historyId;
      mapped['promotion'] = 1;
      mapped['promo_group_id'] = promoGroupId;
      mapped['promo_group_name'] = promoGroupName;
      mapped['promo_type'] = selectedPromoTypeName;
      return mapped;
    }).toList();
    hasChanges = true;
    notifyListeners();
  }

  bool isDuplicateInGroup(String itemName, {dynamic editingItemId}) {
    return itemsInGroup.any((item) {
      if (editingItemId != null) {
        return item['item_id'] != editingItemId && item['name'] == itemName;
      }
      return item['name'] == itemName;
    });
  }

  Future<bool> itemNameExistsInDb({
    required String itemName,
    required int listId,
    required int? historyId,
    dynamic currentItemId,
  }) async {
    if (isHistoryMode) {
      return _itemRepository.itemExistsWithNameInHistory(
        itemName,
        historyId!,
        excludeItemId: (currentItemId is int) ? currentItemId : null,
        excludeGroupId: promoGroupId,
      );
    }
    return _itemRepository.itemExistsWithNameInTitle(
      itemName,
      listId,
      excludeItemId: (currentItemId is int) ? currentItemId : null,
      excludeGroupId: promoGroupId,
    );
  }

  Future<bool> barcodeExists({
    required String barcode,
    required int listId,
    required int? historyId,
  }) async {
    if (isHistoryMode) {
      return _itemRepository.itemExistsWithBarcodeInHistory(
        barcode,
        historyId!,
      );
    }
    return _itemRepository.itemExistsWithBarcodeInTitle(barcode, listId);
  }

  Future<Map<String, dynamic>?> findItemByBarcode({
    required String barcode,
    required int listId,
    required int? historyId,
  }) {
    if (isHistoryMode) {
      return _itemRepository.getItemByBarcodeAndHistoryId(barcode, historyId!);
    }
    return _itemRepository.getItemByBarcodeAndTitleId(barcode, listId);
  }

  Future<Map<String, dynamic>?> findLatestItemTemplateByBarcode(
    String barcode,
  ) {
    return _itemRepository.getLatestItemTemplateByBarcode(barcode);
  }

  String? _catalogPromoLabelForSave() {
    if (selectedCatalogPromoId == null) return null;
    for (final p in availablePromotions) {
      if (p['promo_id'] == selectedCatalogPromoId) {
        return p['promo_name'] as String?;
      }
    }
    return null;
  }

  void upsertItem({
    required Map<String, dynamic> resultData,
    required bool isEditingItem,
    required int listId,
    required int? historyId,
    required String promoGroupName,
  }) {
    if (isEditingItem) {
      final index = itemsInGroup.indexWhere(
        (item) => item['item_id'] == resultData['item_id'],
      );
      if (index != -1) {
        final updatedItem = Map<String, dynamic>.from(itemsInGroup[index]);
        updatedItem['name'] = resultData['name'];
        updatedItem['barcode'] = resultData['barcode'];
        updatedItem['price'] = resultData['price'];
        updatedItem['quantity'] = resultData['quantity'];
        _clearSingleItemPromoFromDraft(updatedItem);
        itemsInGroup[index] = updatedItem;
      }
    } else {
      final row = Map<String, dynamic>.from(resultData);
      _clearSingleItemPromoFromDraft(row);
      itemsInGroup.add({
        ...row,
        'title_id': listId,
        'history_id': historyId,
        'promotion': 1,
        'promo_group_id': promoGroupId,
        'promo_group_name': promoGroupName,
        'promo_type': _selectedPromoTypeName(),
      });
    }
    hasChanges = true;
    notifyListeners();
  }

  Future<SavePromotionGroupResult> saveChanges({
    required String groupName,
    required int listId,
    required int? historyId,
    String? conditionValue,
  }) async {
    const incompleteResult = SavePromotionGroupResult.error(
      'ข้อมูลไม่ครบ',
      'กรุณากรอกข้อมูลให้ครบถ้วน',
    );
    final selectedPromoTypeName = _selectedPromoTypeName();
    if (selectedPromoTypeName == null || selectedPromoTypeName.trim().isEmpty) {
      return incompleteResult;
    }
    if (availablePromotions.isNotEmpty && selectedCatalogPromoId == null) {
      return incompleteResult;
    }
    final normalizedCondition = conditionValue?.trim();
    if (selectedCatalogPromoId == 1301 || selectedCatalogPromoId == 2301) {
      if (normalizedCondition == null || normalizedCondition.isEmpty) {
        return incompleteResult;
      }
    }
    if (selectedCatalogPromoId == 1201 &&
        !_isValidPriceOverrideCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 1101 &&
        !_isValidFlexibleTypedDiscountCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 1102 &&
        !_isValidThresholdDiscountConditionWithRequiredUnit(
          normalizedCondition,
          requiredThresholdUnit: 'unit',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 1103 &&
        !_isValidThresholdDiscountConditionWithRequiredUnit(
          normalizedCondition,
          requiredThresholdUnit: 'bath',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 2101 &&
        !_isValidThresholdDiscountConditionWithRequiredUnit(
          normalizedCondition,
          requiredThresholdUnit: 'unit',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 2102 &&
        !_isValidThresholdDiscountConditionWithRequiredUnit(
          normalizedCondition,
          requiredThresholdUnit: 'bath',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 202 &&
        !_isValidPairSpecialPriceCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 2204 &&
        !_isValidSpecialSetCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if ((selectedCatalogPromoId == 1202 || selectedCatalogPromoId == 2201) &&
        !_isValidNextItemSpecialPriceCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if ((selectedCatalogPromoId == 1203 || selectedCatalogPromoId == 2202) &&
        !_isValidPriceWhenThresholdMetConditionWithRequiredThresholdUnit(
          normalizedCondition,
          requiredThresholdUnit: 'unit',
        )) {
      return incompleteResult;
    }
    if ((selectedCatalogPromoId == 1204 || selectedCatalogPromoId == 2203) &&
        !_isValidPriceWhenThresholdMetConditionWithRequiredThresholdUnit(
          normalizedCondition,
          requiredThresholdUnit: 'bath',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 301 &&
        !_isValidTradeInSpecialPriceCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 302 &&
        !_isValidTradeInFreeNoCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 303 &&
        !_isValidTradeInFreeWhenThreshold(normalizedCondition)) {
      return incompleteResult;
    }
    if ((selectedCatalogPromoId == 1302 || selectedCatalogPromoId == 2302) &&
        !_isValidTradeInFreeWhenThresholdWithRequiredUnit(
          normalizedCondition,
          requiredThresholdUnit: 'bath',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 401 &&
        !_isValidMemberSpecialPriceCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 402 &&
        !_isValidMemberDiscountCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 3401 &&
        !_isValidGroupAmountDiscountCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 3402 &&
        !_isValidGroupPercentDiscountCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 3403 &&
        !_isValidBillFlexibleWhenThresholdCondition(
          normalizedCondition,
          requiredThresholdUnit: 'bath',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 3404 &&
        !_isValidBillFlexibleWhenThresholdCondition(
          normalizedCondition,
          requiredThresholdUnit: 'unit',
        )) {
      return incompleteResult;
    }
    bool isDuplicate;
    if (isHistoryMode) {
      isDuplicate = await _promotionRepository
          .checkDuplicatePromoGroupNameInHistory(
            groupName,
            historyId!,
            promoGroupId,
          );
    } else {
      isDuplicate = await _promotionRepository.checkDuplicatePromoGroupName(
        groupName,
        listId,
        promoGroupId,
      );
    }

    if (isDuplicate) {
      return SavePromotionGroupResult.error(
        'ชื่อกลุ่มสินค้าซ้ำ',
        'มีกลุ่มสินค้า "$groupName" อยู่ในรายการนี้แล้ว',
      );
    }

    final catalogLabel = _catalogPromoLabelForSave();

    final String displayName = selectedCatalogPromoId != null
        ? PromotionDisplayNameService.forPromoLine(
            promoId: selectedCatalogPromoId!,
            conditionValue: normalizedCondition ?? '',
            catalogPromoName: catalogLabel,
          )
        : '';

    await _promotionRepository.createOrUpdatePromotionGroup(
      groupId: promoGroupId,
      listId: listId,
      name: groupName,
      type: selectedPromoTypeName,
      selectedCatalogPromoId: selectedCatalogPromoId,
      catalogPromoLabel: catalogLabel,
      conditionValue: normalizedCondition,
      displayName: displayName,
    );

    for (var i = 0; i < itemsInGroup.length; i++) {
      itemsInGroup[i]['promo_group_name'] = groupName;
      itemsInGroup[i]['promo_type'] = selectedPromoTypeName;
    }

    await _promotionRepository.savePromoItems(
      itemsInGroup,
      promoGroupId,
      groupName,
      selectedPromoTypeName,
      listId,
      historyId,
      selectedCatalogPromoId: selectedCatalogPromoId,
      catalogPromoLabel: catalogLabel,
      conditionValue: normalizedCondition,
    );

    hasChanges = false;
    notifyListeners();
    return const SavePromotionGroupResult.success();
  }

  bool _isValidPriceOverrideCondition(String? raw) {
    final value = double.tryParse((raw ?? '').trim());
    return value != null && value > 0;
  }

  bool _isValidTypedDiscountCondition(
    String? raw, {
    required String requiredUnit,
    double? maxValue,
  }) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 2) return false;
    final value = double.tryParse(parts[0].trim());
    final unit = parts[1].trim().toLowerCase();
    if (value == null || value <= 0) return false;
    if (maxValue != null && value > maxValue) return false;
    return unit == requiredUnit;
  }

  bool _isValidThresholdDiscountCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 4) return false;
    final discountValue = double.tryParse(parts[0].trim());
    final discountUnit = parts[1].trim().toLowerCase();
    final thresholdValue = double.tryParse(parts[2].trim());
    final thresholdUnit = parts[3].trim().toLowerCase();

    if (discountValue == null || discountValue <= 0) return false;
    if (thresholdValue == null || thresholdValue <= 0) return false;
    if (discountUnit != 'pct' && discountUnit != 'bath') return false;
    if (thresholdUnit != 'unit' && thresholdUnit != 'bath') return false;
    if (discountUnit == 'pct' && discountValue > 100) return false;
    return true;
  }

  bool _isValidThresholdDiscountConditionWithRequiredUnit(
    String? raw, {
    required String requiredThresholdUnit,
  }) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 4) return false;
    if (!_isValidThresholdDiscountCondition(text)) return false;
    final thresholdUnit = parts[3].trim().toLowerCase();
    return thresholdUnit == requiredThresholdUnit;
  }

  bool _isValidFlexibleTypedDiscountCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 2) return false;
    final value = double.tryParse(parts[0].trim());
    final unit = parts[1].trim().toLowerCase();
    if (value == null || value <= 0) return false;
    if (unit != 'bath' && unit != 'pct') return false;
    if (unit == 'pct' && value > 100) return false;
    return true;
  }

  bool _isValidPriceWhenThresholdMetCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 4) return false;
    final targetPrice = double.tryParse(parts[0].trim());
    final priceUnit = parts[1].trim().toLowerCase();
    final thresholdValue = double.tryParse(parts[2].trim());
    final thresholdUnit = parts[3].trim().toLowerCase();

    if (targetPrice == null || targetPrice <= 0) return false;
    if (thresholdValue == null || thresholdValue <= 0) return false;
    if (priceUnit != 'bath') return false;
    if (thresholdUnit != 'unit') return false;
    return true;
  }

  bool _isValidPriceWhenThresholdMetConditionWithRequiredThresholdUnit(
    String? raw, {
    required String requiredThresholdUnit,
  }) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 4) return false;
    final targetPrice = double.tryParse(parts[0].trim());
    final priceUnit = parts[1].trim().toLowerCase();
    final thresholdValue = double.tryParse(parts[2].trim());
    final thresholdUnit = parts[3].trim().toLowerCase();

    if (targetPrice == null || targetPrice <= 0) return false;
    if (thresholdValue == null || thresholdValue <= 0) return false;
    if (priceUnit != 'bath') return false;
    if (thresholdUnit != requiredThresholdUnit) return false;
    return true;
  }

  bool _isValidPairSpecialPriceCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 4) return false;
    final targetPrice = double.tryParse(parts[0].trim());
    final priceUnit = parts[1].trim().toLowerCase();
    final thresholdValue = double.tryParse(parts[2].trim());
    final thresholdUnit = parts[3].trim().toLowerCase();

    if (targetPrice == null || targetPrice <= 0) return false;
    if (priceUnit != 'bath') return false;
    if (thresholdValue != 2) return false;
    if (thresholdUnit != 'unit') return false;
    return true;
  }

  bool _isValidMultiBundleSpecialPriceCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 4) return false;
    final targetPrice = double.tryParse(parts[0].trim());
    final priceUnit = parts[1].trim().toLowerCase();
    final thresholdValue = double.tryParse(parts[2].trim());
    final thresholdUnit = parts[3].trim().toLowerCase();

    if (targetPrice == null || targetPrice <= 0) return false;
    if (priceUnit != 'bath') return false;
    if (thresholdValue == null || thresholdValue <= 0) return false;
    if (thresholdUnit != 'unit') return false;
    return true;
  }

  bool _isValidNextItemSpecialPriceCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 2) return false;
    final nth = int.tryParse(parts[0].trim());
    final specialPrice = double.tryParse(parts[1].trim());
    if (nth == null || nth <= 1) return false;
    if (specialPrice == null || specialPrice < 0) return false;
    return true;
  }

  bool _isValidSpecialSetCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) return false;
      final setPriceRaw = decoded['setPrice'];
      final setPrice = setPriceRaw is num
          ? setPriceRaw.toDouble()
          : double.tryParse(setPriceRaw?.toString() ?? '');
      if (setPrice == null || setPrice <= 0) return false;

      final reqRaw = decoded['requirements'];
      if (reqRaw is! Map || reqRaw.isEmpty) return false;
      for (final entry in reqRaw.entries) {
        final key = entry.key.toString().trim();
        final value = entry.value;
        final qty = value is num
            ? value.toInt()
            : int.tryParse(value?.toString() ?? '');
        if (key.isEmpty || qty == null || qty <= 0) return false;
      }
      return true;
    } catch (_) {
      // backward compatibility for old "299" or "299:bath"
      final setPriceRaw = text.split(':').first.trim();
      final setPrice = double.tryParse(setPriceRaw);
      return setPrice != null && setPrice > 0;
    }
  }

  bool _isValidTradeInSpecialPriceCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 2) return false;
    final specialPrice = double.tryParse(parts[0].trim());
    final maxRedeemQtyRaw = parts[1].trim();
    final maxRedeemQty = maxRedeemQtyRaw.isEmpty
        ? null
        : int.tryParse(maxRedeemQtyRaw);
    if (specialPrice == null || specialPrice < 0) return false;
    if (maxRedeemQty != null && maxRedeemQty <= 0) return false;
    return true;
  }

  bool _isValidTradeInFreeNoCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return true;
    final freeQty = int.tryParse(text);
    return freeQty != null && freeQty > 0;
  }

  bool _isValidTradeInFreeWhenThreshold(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 3) return false;
    final freeQtyRaw = parts[0].trim();
    final thresholdValue = double.tryParse(parts[1].trim());
    final thresholdUnit = parts[2].trim().toLowerCase();
    if (freeQtyRaw.isNotEmpty) {
      final freeQty = int.tryParse(freeQtyRaw);
      if (freeQty == null || freeQty <= 0) return false;
    }
    if (thresholdValue == null || thresholdValue <= 0) return false;
    if (thresholdUnit != 'unit' && thresholdUnit != 'bath') return false;
    return true;
  }

  bool _isValidTradeInFreeWhenThresholdWithRequiredUnit(
    String? raw, {
    required String requiredThresholdUnit,
  }) {
    final text = (raw ?? '').trim();
    if (!_isValidTradeInFreeWhenThreshold(text)) return false;
    final parts = text.split(':');
    if (parts.length != 3) return false;
    final thresholdUnit = parts[2].trim().toLowerCase();
    return thresholdUnit == requiredThresholdUnit;
  }

  bool _isValidMemberSpecialPriceCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 2) return false;
    final specialPrice = double.tryParse(parts[0].trim());
    final maxDiscountQtyRaw = parts[1].trim();
    final maxDiscountQty = maxDiscountQtyRaw.isEmpty
        ? null
        : int.tryParse(maxDiscountQtyRaw);
    if (specialPrice == null || specialPrice < 0) return false;
    if (maxDiscountQty != null && maxDiscountQty <= 0) return false;
    return true;
  }

  bool _isValidMemberDiscountCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 3) return false;
    final maxDiscountQtyRaw = parts[0].trim();
    final maxDiscountQty = maxDiscountQtyRaw.isEmpty
        ? null
        : int.tryParse(maxDiscountQtyRaw);
    final unit = parts[1].trim().toLowerCase();
    final discountValue = double.tryParse(parts[2].trim());
    if (maxDiscountQty != null && maxDiscountQty <= 0) return false;
    if (discountValue == null || discountValue <= 0) return false;
    if (unit != 'bath' && unit != 'pct') return false;
    if (unit == 'pct' && discountValue > 100) return false;
    return true;
  }

  bool _isValidGroupAmountDiscountCondition(String? raw) {
    final value = double.tryParse((raw ?? '').trim());
    return value != null && value > 0;
  }

  bool _isValidGroupPercentDiscountCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 1 && parts.length != 2) return false;
    final percent = double.tryParse(parts[0].trim());
    if (percent == null || percent <= 0 || percent > 100) return false;
    if (parts.length == 2) {
      final maxCapRaw = parts[1].trim();
      if (maxCapRaw.isNotEmpty) {
        final maxCap = double.tryParse(maxCapRaw);
        if (maxCap == null || maxCap <= 0) return false;
      }
    }
    return true;
  }

  bool _isValidGroupAmountWhenThresholdCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 2) return false;
    final amount = double.tryParse(parts[0].trim());
    final threshold = double.tryParse(parts[1].trim());
    if (amount == null || amount <= 0) return false;
    if (threshold == null || threshold <= 0) return false;
    return true;
  }

  bool _isValidGroupPercentWhenThresholdCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 2 && parts.length != 3) return false;
    final percent = double.tryParse(parts[0].trim());
    final threshold = double.tryParse(parts[1].trim());
    if (percent == null || percent <= 0 || percent > 100) return false;
    if (threshold == null || threshold <= 0) return false;
    if (parts.length == 3) {
      final maxCapRaw = parts[2].trim();
      if (maxCapRaw.isNotEmpty) {
        final maxCap = double.tryParse(maxCapRaw);
        if (maxCap == null || maxCap <= 0) return false;
      }
    }
    return true;
  }

  bool _isValidBillFlexibleWhenThresholdCondition(
    String? raw, {
    required String requiredThresholdUnit,
  }) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 4 && parts.length != 5) return false;

    final discount = double.tryParse(parts[0].trim());
    final discountUnit = parts[1].trim().toLowerCase();
    final threshold = double.tryParse(parts[2].trim());
    final thresholdUnit = parts[3].trim().toLowerCase();
    if (discount == null || discount <= 0) return false;
    if (threshold == null || threshold <= 0) return false;
    if (discountUnit != 'bath' && discountUnit != 'pct') return false;
    if (thresholdUnit != requiredThresholdUnit) return false;
    if (discountUnit == 'pct' && discount > 100) return false;

    if (discountUnit == 'pct') {
      if (parts.length != 5) return false;
      final maxCap = double.tryParse(parts[4].trim());
      if (maxCap == null || maxCap <= 0) return false;
    } else if (parts.length != 4) {
      return false;
    }

    return true;
  }
}
