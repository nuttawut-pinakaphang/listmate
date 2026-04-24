import 'package:flutter/foundation.dart';
import 'package:listmate/models/promotion_condition_draft.dart';
import 'package:listmate/repositories/item_repository.dart';
import 'package:listmate/repositories/promotion_repository.dart';
import 'package:listmate/services/promotion_condition_codec_service.dart';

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

  PromotionConditionDraft? decodeExistingConditionDraft({required int promoId}) {
    final raw = existingConditionValue.trim();
    if (raw.isEmpty) return null;
    return PromotionConditionCodecService.decode(promoId: promoId, raw: raw);
  }

  String? buildConditionValueForSave({
    required int promoId,
    required PromotionConditionDraft draft,
  }) {
    return PromotionConditionCodecService.encode(promoId: promoId, draft: draft);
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

  void updateGroupNameState(String groupName) {
    final bool empty = groupName.trim().isEmpty;
    isGroupNameEmpty = empty;
    hasChanges = true;
    updateInputLockState();
    notifyListeners();
  }

  void updateInputLockState() {
    final typeOk =
        !isGroupNameEmpty &&
        selectedPromoTypeId != null;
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
    itemsInGroup = itemsFromDb.map((item) => Map<String, dynamic>.from(item)).toList();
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
      return _itemRepository.itemExistsWithBarcodeInHistory(barcode, historyId!);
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
        itemsInGroup[index] = updatedItem;
      }
    } else {
      itemsInGroup.add({
        ...resultData,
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
    final selectedPromoTypeName = _selectedPromoTypeName();
    if (selectedPromoTypeName == null || selectedPromoTypeName.trim().isEmpty) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'กรุณาเลือกประเภทโปรโมชัน',
      );
    }
    if (availablePromotions.isNotEmpty &&
        selectedCatalogPromoId == null) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'กรุณาเลือกโปรโมชัน',
      );
    }
    final normalizedCondition = conditionValue?.trim();
    if (selectedCatalogPromoId == 201) {
      if (normalizedCondition == null || normalizedCondition.isEmpty) {
        return const SavePromotionGroupResult.error(
          'ข้อมูลไม่ครบ',
          'โปรโมชันซื้อแถมต้องระบุเงื่อนไข "ซื้อ:แถม" เช่น 2:1',
        );
      }
    }
    if (selectedCatalogPromoId == 102 &&
        !_isValidPriceOverrideCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 102 ต้องระบุ "ราคาหลังลด" เป็นตัวเลขมากกว่า 0',
      );
    }
    if (selectedCatalogPromoId == 103 &&
        !_isValidTypedDiscountCondition(
          normalizedCondition,
          requiredUnit: 'pct',
          maxValue: 100,
        )) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 103 ต้องระบุรูปแบบ เช่น 10:pct (1-100)',
      );
    }
    if (selectedCatalogPromoId == 104 &&
        !_isValidTypedDiscountCondition(
          normalizedCondition,
          requiredUnit: 'bath',
        )) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 104 ต้องระบุรูปแบบ เช่น 10:bath',
      );
    }
    if (selectedCatalogPromoId == 105 &&
        !_isValidThresholdDiscountCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 105 ต้องเป็นรูปแบบ เช่น 20:pct:2:unit หรือ 20:bath:2:bath',
      );
    }
    if (selectedCatalogPromoId == 202 &&
        !_isValidPairSpecialPriceCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 202 ต้องเป็นรูปแบบ เช่น 180:bath:2:unit',
      );
    }
    if (selectedCatalogPromoId == 203 &&
        !_isValidMultiBundleSpecialPriceCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 203 ต้องเป็นรูปแบบ เช่น 250:bath:3:unit',
      );
    }
    if (selectedCatalogPromoId == 205 &&
        !_isValidNextItemSpecialPriceCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 205 ต้องเป็นรูปแบบ เช่น 2:1 (ชิ้นที่:ราคา)',
      );
    }
    if (selectedCatalogPromoId == 106 &&
        !_isValidPriceWhenThresholdMetCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 106 ต้องเป็นรูปแบบ เช่น 80:bath:2:unit หรือ 80:bath:500:bath',
      );
    }
    if (selectedCatalogPromoId == 301 &&
        !_isValidTradeInSpecialPriceCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 301 ต้องเป็นรูปแบบ เช่น 99:1 (ราคา:จำนวนที่แลกได้)',
      );
    }
    if (selectedCatalogPromoId == 302 &&
        !_isValidTradeInFreeNoCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 302 ต้องเป็นค่าว่าง (ไม่จำกัด) หรือจำนวนเต็มบวก เช่น 2',
      );
    }
    if (selectedCatalogPromoId == 303 &&
        !_isValidTradeInFreeWhenThreshold(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 303 ต้องเป็นรูปแบบ เช่น :3:unit หรือ 2:500:bath',
      );
    }
    if (selectedCatalogPromoId == 401 &&
        !_isValidMemberSpecialPriceCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 401 ต้องเป็นรูปแบบ เช่น 99:2 (ราคา:จำนวนที่ลด)',
      );
    }
    if (selectedCatalogPromoId == 402 &&
        !_isValidMemberDiscountCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 402 ต้องเป็นรูปแบบ เช่น 2:pct:10 หรือ 2:bath:20',
      );
    }
    if (selectedCatalogPromoId == 501 &&
        !_isValidGroupAmountDiscountCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 501 ต้องเป็นจำนวนเงิน เช่น 50',
      );
    }
    if (selectedCatalogPromoId == 502 &&
        !_isValidGroupPercentDiscountCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 502 ต้องเป็นรูปแบบ เช่น 10 หรือ 10:100',
      );
    }
    if (selectedCatalogPromoId == 503 &&
        !_isValidGroupAmountWhenThresholdCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 503 ต้องเป็นรูปแบบ เช่น 50:500',
      );
    }
    if (selectedCatalogPromoId == 504 &&
        !_isValidGroupPercentWhenThresholdCondition(normalizedCondition)) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'โปรโมชัน 504 ต้องเป็นรูปแบบ เช่น 10:500 หรือ 10:500:100',
      );
    }
    final isBillLevelPromo = selectedCatalogPromoId == 501 ||
        selectedCatalogPromoId == 502 ||
        selectedCatalogPromoId == 503 ||
        selectedCatalogPromoId == 504;
    if (!isBillLevelPromo && itemsInGroup.isEmpty) {
      return const SavePromotionGroupResult.error(
        'ข้อมูลไม่ครบ',
        'กรุณาเพิ่มสินค้าอย่างน้อย 1 รายการในกลุ่มนี้',
      );
    }

    bool isDuplicate;
    if (isHistoryMode) {
      isDuplicate = await _promotionRepository.checkDuplicatePromoGroupNameInHistory(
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

    await _promotionRepository.createOrUpdatePromotionGroup(
      groupId: promoGroupId,
      listId: listId,
      name: groupName,
      type: selectedPromoTypeName,
      selectedCatalogPromoId: selectedCatalogPromoId,
      catalogPromoLabel: catalogLabel,
      conditionValue: normalizedCondition,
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

  bool _isValidTradeInSpecialPriceCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 2) return false;
    final specialPrice = double.tryParse(parts[0].trim());
    final maxRedeemQty = int.tryParse(parts[1].trim());
    if (specialPrice == null || specialPrice < 0) return false;
    if (maxRedeemQty == null || maxRedeemQty <= 0) return false;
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

  bool _isValidMemberSpecialPriceCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 2) return false;
    final specialPrice = double.tryParse(parts[0].trim());
    final maxDiscountQty = int.tryParse(parts[1].trim());
    if (specialPrice == null || specialPrice < 0) return false;
    if (maxDiscountQty == null || maxDiscountQty <= 0) return false;
    return true;
  }

  bool _isValidMemberDiscountCondition(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 3) return false;
    final maxDiscountQty = int.tryParse(parts[0].trim());
    final unit = parts[1].trim().toLowerCase();
    final discountValue = double.tryParse(parts[2].trim());
    if (maxDiscountQty == null || maxDiscountQty <= 0) return false;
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

}
