import 'package:listmate/models/discount_model.dart';
import 'package:listmate/services/database_helper.dart';

class ListRepository {
  ListRepository({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  final DBHelper _dbHelper;

  Future<int> createNewTitle(String title) => _dbHelper.createNewTitle(title);
  Future<String> findNextAvailableTitle(String title) =>
      _dbHelper.findNextAvailableTitle(title);
  Future<void> deleteListById(int id) => _dbHelper.deleteListById(id);
  Future<bool> historyTitleExists(String title) => _dbHelper.historyTitleExists(title);
  Future<void> updateTitleText(String oldTitle, String newTitle) =>
      _dbHelper.updateTitleText(oldTitle, newTitle);
  Future<void> updateTitleTextById(int id, String title) =>
      _dbHelper.updateTitleTextById(id, title);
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

  Future<List<Map<String, dynamic>>> getAllDataByTitleId(int listId) =>
      _dbHelper.getAllDataByTitleId(listId);
  Future<List<Map<String, dynamic>>> getPromotionGroups(int listId) =>
      _dbHelper.getPromotionGroups(listId);
  Future<void> updateItemCheckoutStatus(int itemId, bool status) =>
      _dbHelper.updateItemCheckoutStatus(itemId, status);
  Future<void> deleteItem(int itemId) => _dbHelper.deleteItem(itemId);
  Future<List<Map<String, dynamic>>> getItemsByPromoGroup(
    String groupId, {
    int? listId,
    int? historyId,
    int? excludeItemId,
  }) =>
      _dbHelper.getItemsByPromoGroup(
        groupId,
        listId: listId,
        historyId: historyId,
        excludeItemId: excludeItemId,
      );

  Future<List<Map<String, dynamic>>> getAllHistoryRecords() =>
      _dbHelper.getAllHistoryRecords();
  Future<void> deleteHistory(int historyId) => _dbHelper.deleteHistory(historyId);

  Future<List<Map<String, dynamic>>> getItemsForHistory(int historyId) =>
      _dbHelper.getItemsForHistory(historyId);
  Future<List<Discount>> getDiscountsForHistory(int historyId) =>
      _dbHelper.getDiscountsForHistory(historyId);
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

  Future<Map<String, dynamic>?> getItemByBarcodeAndHistoryId(
    String barcode,
    int historyId,
  ) => _dbHelper.getItemByBarcodeAndHistoryId(barcode, historyId);
  Future<Map<String, dynamic>?> getItemByBarcodeAndTitleId(
    String barcode,
    int titleId,
  ) => _dbHelper.getItemByBarcodeAndTitleId(barcode, titleId);

  Future<bool> itemExistsWithNameInHistory(
    String name,
    int historyId, {
    int? excludeItemId,
    String? excludeGroupId,
  }) => _dbHelper.itemExistsWithNameInHistory(
        name,
        historyId,
        excludeItemId: excludeItemId,
        excludeGroupId: excludeGroupId,
      );
  Future<bool> itemExistsWithNameInTitle(
    String name,
    int titleId, {
    int? excludeItemId,
    String? excludeGroupId,
  }) => _dbHelper.itemExistsWithNameInTitle(
        name,
        titleId,
        excludeItemId: excludeItemId,
        excludeGroupId: excludeGroupId,
      );

  Future<List<String>> getAllItemNamesInHistory(int historyId) =>
      _dbHelper.getAllItemNamesInHistory(historyId);
  Future<List<String>> getAllItemNamesInTitle(int titleId) =>
      _dbHelper.getAllItemNamesInTitle(titleId);

  Future<void> updateItem(int itemId, Map<String, dynamic> itemData) =>
      _dbHelper.updateItem(itemId, itemData);
  Future<void> insertItem(Map<String, dynamic> itemData) =>
      _dbHelper.insertItem(itemData);

  Future<String> getNextAvailablePromoGroupName(String baseName, int listId) =>
      _dbHelper.getNextAvailablePromoGroupName(baseName, listId);
  Future<void> createOrUpdatePromotionGroup({
    required String groupId,
    required int listId,
    required String name,
    required String type,
  }) =>
      _dbHelper.createOrUpdatePromotionGroup(
        groupId: groupId,
        listId: listId,
        name: name,
        type: type,
      );

  Future<bool> checkDuplicatePromoGroupNameInHistory(
    String groupName,
    int historyId,
    String currentGroupId,
  ) =>
      _dbHelper.checkDuplicatePromoGroupNameInHistory(
        groupName,
        historyId,
        currentGroupId,
      );
  Future<bool> checkDuplicatePromoGroupName(
    String groupName,
    int listId,
    String currentGroupId,
  ) =>
      _dbHelper.checkDuplicatePromoGroupName(groupName, listId, currentGroupId);
  Future<void> savePromoItems(
    List<Map<String, dynamic>> itemsInGroup,
    String groupId,
    String groupName,
    String type,
    int listId,
    int? historyId,
  ) =>
      _dbHelper.savePromoItems(
        itemsInGroup,
        groupId,
        groupName,
        type,
        listId,
        historyId,
      );

  Future<void> deletePromotionGroup(String groupId) =>
      _dbHelper.deletePromotionGroup(groupId);

  Future<bool> itemExistsWithBarcodeInHistory(String barcode, int historyId) =>
      _dbHelper.itemExistsWithBarcodeInHistory(barcode, historyId);
  Future<bool> itemExistsWithBarcodeInTitle(String barcode, int titleId) =>
      _dbHelper.itemExistsWithBarcodeInTitle(barcode, titleId);
}
