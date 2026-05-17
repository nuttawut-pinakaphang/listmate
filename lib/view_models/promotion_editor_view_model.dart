import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:listmate/models/promotion_condition_draft.dart';
import 'package:listmate/repositories/item_repository.dart';
import 'package:listmate/repositories/promotion_repository.dart';
import 'package:listmate/services/promotion_condition_codec_service.dart';
import 'package:listmate/services/promotion_display_name_service.dart';

class SavePromotionResult {
  final bool success;
  final String? errorTitle;
  final String? errorMessage;

  const SavePromotionResult.success()
    : success = true,
      errorTitle = null,
      errorMessage = null;

  const SavePromotionResult.error(this.errorTitle, this.errorMessage)
    : success = false;
}

class PromotionEditorViewModel extends ChangeNotifier {
  PromotionEditorViewModel({
    ItemRepository? itemRepository,
    PromotionRepository? promotionRepository,
  }) : _itemRepository = itemRepository ?? ItemRepository(),
       _promotionRepository = promotionRepository ?? PromotionRepository();

  final ItemRepository _itemRepository;
  final PromotionRepository _promotionRepository;
  List<Map<String, dynamic>> itemsInPromotion = [];
  bool isPromotionNameEmpty = true;
  bool hasChanges = false;
  bool isInputUnlocked = false;
  bool isHistoryMode = false;
  bool isLoading = false;

  late String promotionId;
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
    required String? editPromotionId,
    required String? editPromotionType,
    required int? historyId,
    required int? itemIdToAutoEdit,
  }) {
    isHistoryMode = historyId != null;
    autoEditItemId = itemIdToAutoEdit;
    itemsInPromotion = [];
    promotionTypes = [];
    availablePromotions = [];
    selectedCatalogPromoId = null;
    existingConditionValue = '';

    if (isEditing && editPromotionId != null) {
      promotionId = editPromotionId;
      // ประเภทตั้งจาก loadPromotionCatalog(initialTypeName: …) หลังโหลดตาราง
      selectedPromoTypeId = null;
    } else {
      promotionId = DateTime.now().millisecondsSinceEpoch.toString();
      selectedPromoTypeId = null;
    }
    updateInputLockState();
    notifyListeners();
  }

  Future<void> loadPromotionCatalog({
    String? promotionIdIfEditing,
    String? initialTypeName,
  }) async {
    promotionTypes = await _promotionRepository.getAllPromotionTypes();

    final typeName = (initialTypeName ?? '').trim();
    if (typeName.isNotEmpty) {
      selectedPromoTypeId = _findPromoTypeIdByName(typeName);
      await _reloadPromotionsForSelectedType();
      if (promotionIdIfEditing != null) {
        final pid = await _promotionRepository.getPromoIdForPromotion(
          promotionIdIfEditing,
        );
        if (pid != null &&
            availablePromotions.any((p) => p['promo_id'] == pid)) {
          selectedCatalogPromoId = pid;
        }
        final promotion = await _promotionRepository.getPromotionById(
          promotionIdIfEditing,
        );
        existingConditionValue = promotion?['condition_value']?.toString() ?? '';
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
    availablePromotions = await _promotionRepository.getPromotionsByTypeId(
      promoTypeId,
    );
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

  void updatePromotionNameState(String promotionName) {
    final bool empty = promotionName.trim().isEmpty;
    isPromotionNameEmpty = empty;
    hasChanges = true;
    updateInputLockState();
    notifyListeners();
  }

  void updateInputLockState() {
    final typeOk = !isPromotionNameEmpty && selectedPromoTypeId != null;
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
      itemsFromDb = await _itemRepository.getItemsByPromotion(
        promotionId,
        historyId: historyId,
      );
    } else {
      itemsFromDb = await _itemRepository.getItemsByPromotion(
        promotionId,
        listId: listId,
      );
    }
    itemsInPromotion = itemsFromDb
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    isLoading = false;
    notifyListeners();
  }

  Map<String, dynamic>? consumeAutoEditItem() {
    if (autoEditItemId == null) return null;
    final item = itemsInPromotion.firstWhere(
      (it) => it['item_id'] == autoEditItemId,
      orElse: () => <String, dynamic>{},
    );
    autoEditItemId = null;
    return item.isEmpty ? null : item;
  }

  void removeItemById(dynamic itemId) {
    itemsInPromotion.removeWhere((item) => item['item_id'] == itemId);
    hasChanges = true;
    notifyListeners();
  }

  void updateItemQuantity(dynamic itemId, int quantity) {
    if (quantity <= 0) return;
    final index = itemsInPromotion.indexWhere((item) => item['item_id'] == itemId);
    if (index == -1) return;
    final updatedItem = Map<String, dynamic>.from(itemsInPromotion[index]);
    updatedItem['quantity'] = quantity;
    itemsInPromotion[index] = updatedItem;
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

  Future<List<Map<String, dynamic>>> loadSelectableItemsForPromotion({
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
      final mappedPromotionId = (item['promotion_id'] ?? '').toString();
      // Allow selecting items that are non-promo, or already in this group.
      if (promo == 0 ||
          mappedPromotionId.isEmpty ||
          mappedPromotionId == promotionId) {
        result.add(item);
      }
    }
    return result;
  }

  void replaceItemsInPromotion({
    required List<Map<String, dynamic>> selectedItems,
    required int listId,
    required int? historyId,
    required String promotionName,
  }) {
    final selectedPromoTypeName = _selectedPromoTypeName();
    itemsInPromotion = selectedItems.map((item) {
      final mapped = Map<String, dynamic>.from(item);
      mapped['title_id'] = listId;
      mapped['history_id'] = historyId;
      mapped['promotion'] = 1;
      mapped['promotion_id'] = promotionId;
      mapped['promotion_name'] = promotionName;
      mapped['promo_type'] = selectedPromoTypeName;
      return mapped;
    }).toList();
    hasChanges = true;
    notifyListeners();
  }

  bool isDuplicateInPromotion(String itemName, {dynamic editingItemId}) {
    return itemsInPromotion.any((item) {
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
        excludePromotionId: promotionId,
      );
    }
    return _itemRepository.itemExistsWithNameInTitle(
      itemName,
      listId,
      excludeItemId: (currentItemId is int) ? currentItemId : null,
      excludePromotionId: promotionId,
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
    required String promotionName,
  }) {
    if (isEditingItem) {
      final index = itemsInPromotion.indexWhere(
        (item) => item['item_id'] == resultData['item_id'],
      );
      if (index != -1) {
        final updatedItem = Map<String, dynamic>.from(itemsInPromotion[index]);
        updatedItem['name'] = resultData['name'];
        updatedItem['barcode'] = resultData['barcode'];
        updatedItem['price'] = resultData['price'];
        updatedItem['quantity'] = resultData['quantity'];
        itemsInPromotion[index] = updatedItem;
      }
    } else {
      final row = Map<String, dynamic>.from(resultData);
      itemsInPromotion.add({
        ...row,
        'title_id': listId,
        'history_id': historyId,
        'promotion': 1,
        'promotion_id': promotionId,
        'promotion_name': promotionName,
        'promo_type': _selectedPromoTypeName(),
      });
    }
    hasChanges = true;
    notifyListeners();
  }

  Future<SavePromotionResult> saveChanges({
    required String promotionName,
    required int listId,
    required int? historyId,
    String? conditionValue,
  }) async {
    const incompleteResult = SavePromotionResult.error(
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
    if (selectedCatalogPromoId == 3002) {
      if (normalizedCondition == null || normalizedCondition.isEmpty) {
        return incompleteResult;
      }
    }
    if (selectedCatalogPromoId == 2001 &&
        !_isValidPriceOverrideCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 1001 &&
        !_isValidFlexibleTypedDiscountCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 1005 &&
        !_isValidSetDiscountCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 1002 &&
        !_isValidThresholdDiscountConditionWithRequiredUnit(
          normalizedCondition,
          requiredThresholdUnit: 'unit',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 1003 &&
        !_isValidThresholdDiscountConditionWithRequiredUnit(
          normalizedCondition,
          requiredThresholdUnit: 'bath',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 2005 &&
        !_isValidSpecialSetCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 2002 &&
        !_isValidNextItemSpecialPriceCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 2003 &&
        !_isValidPriceWhenThresholdMetConditionWithRequiredThresholdUnit(
          normalizedCondition,
          requiredThresholdUnit: 'unit',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 2004 &&
        !_isValidPriceWhenThresholdMetConditionWithRequiredThresholdUnit(
          normalizedCondition,
          requiredThresholdUnit: 'bath',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 3004 &&
        !_isValidFreeGiftSetCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 3003 &&
        !_isValidTradeInFreeWhenThresholdWithRequiredUnit(
          normalizedCondition,
          requiredThresholdUnit: 'bath',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 4001 &&
        !_isValidBillAmountDiscountCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 4002 &&
        !_isValidBillPercentDiscountCondition(normalizedCondition)) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 4003 &&
        !_isValidBillFlexibleWhenThresholdCondition(
          normalizedCondition,
          requiredThresholdUnit: 'bath',
        )) {
      return incompleteResult;
    }
    if (selectedCatalogPromoId == 4004 &&
        !_isValidBillFlexibleWhenThresholdCondition(
          normalizedCondition,
          requiredThresholdUnit: 'unit',
        )) {
      return incompleteResult;
    }
    bool isDuplicate;
    if (isHistoryMode) {
      isDuplicate = await _promotionRepository
          .checkDuplicatePromotionNameInHistory(
            promotionName,
            historyId!,
            promotionId,
          );
    } else {
      isDuplicate = await _promotionRepository.checkDuplicatePromotionName(
        promotionName,
        listId,
        promotionId,
      );
    }

    if (isDuplicate) {
      return SavePromotionResult.error(
        'ชื่อโปรโมชันสินค้าซ้ำ',
        'มีโปรโมชันสินสินค้า "$promotionName" อยู่ในรายการนี้แล้ว',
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

    await _promotionRepository.createOrUpdatePromotion(
      promotionId: promotionId,
      listId: listId,
      name: promotionName,
      type: selectedPromoTypeName,
      selectedCatalogPromoId: selectedCatalogPromoId,
      catalogPromoLabel: catalogLabel,
      conditionValue: normalizedCondition,
      displayName: displayName,
    );

    for (var i = 0; i < itemsInPromotion.length; i++) {
      itemsInPromotion[i]['promotion_name'] = promotionName;
      itemsInPromotion[i]['promo_type'] = selectedPromoTypeName;
    }

    await _promotionRepository.savePromotionItems(
      itemsInPromotion,
      promotionId,
      promotionName,
      selectedPromoTypeName,
      listId,
      historyId,
      selectedCatalogPromoId: selectedCatalogPromoId,
      catalogPromoLabel: catalogLabel,
      conditionValue: normalizedCondition,
    );

    hasChanges = false;
    notifyListeners();
    return const SavePromotionResult.success();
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

  bool _isValidFreeGiftSetCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) return false;

      bool parseMap(dynamic mapRaw) {
        if (mapRaw is! Map || mapRaw.isEmpty) return false;
        for (final entry in mapRaw.entries) {
          final key = entry.key.toString().trim();
          final value = entry.value;
          final qty = value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');
          if (key.isEmpty || qty == null || qty <= 0) return false;
        }
        return true;
      }

      if (!parseMap(decoded['buyRequirements'])) return false;
      if (!parseMap(decoded['freeItems'])) return false;
      return true;
    } catch (_) {
      return false;
    }
  }

  bool _isValidSetDiscountCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) return false;
      final dvRaw = decoded['discountValue'];
      final dv = dvRaw is num
          ? dvRaw.toDouble()
          : double.tryParse(dvRaw?.toString() ?? '');
      if (dv == null || dv <= 0) return false;
      final unit = (decoded['discountUnit'] as String?)?.trim() ?? '';
      if (unit != 'bath' && unit != 'pct') return false;
      if (unit == 'pct' && dv > 100) return false;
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
      return false;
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

  bool _isValidBillAmountDiscountCondition(String? raw) {
    final value = double.tryParse((raw ?? '').trim());
    return value != null && value > 0;
  }

  bool _isValidBillPercentDiscountCondition(String? raw) {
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

  bool _isValidBillAmountWhenThresholdCondition(String? raw) {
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

  bool _isValidBillPercentWhenThresholdCondition(String? raw) {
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
