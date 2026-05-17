import 'package:listmate/services/database_helper.dart';

class ItemRepository {
  ItemRepository({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  final DBHelper _dbHelper;

  Future<List<Map<String, dynamic>>> getAllDataByTitleId(int listId) =>
      _dbHelper.getAllDataByTitleId(listId);
  Future<void> updateItemCheckoutStatus(int itemId, bool status) =>
      _dbHelper.updateItemCheckoutStatus(itemId, status);
  Future<int> updateItemQuantity(int itemId, int newQuantity) =>
      _dbHelper.updateItemQuantity(itemId, newQuantity);
  Future<void> deleteItem(int itemId) => _dbHelper.deleteItem(itemId);

  Future<List<Map<String, dynamic>>> getItemsByPromotion(
    String promotionId, {
    int? listId,
    int? historyId,
    int? excludeItemId,
  }) =>
      _dbHelper.getItemsByPromotion(
        promotionId,
        listId: listId,
        historyId: historyId,
        excludeItemId: excludeItemId,
      );

  Future<Map<String, dynamic>?> getItemByBarcodeAndHistoryId(
    String barcode,
    int historyId,
  ) => _dbHelper.getItemByBarcodeAndHistoryId(barcode, historyId);
  Future<Map<String, dynamic>?> getItemByBarcodeAndTitleId(
    String barcode,
    int titleId,
  ) => _dbHelper.getItemByBarcodeAndTitleId(barcode, titleId);
  Future<Map<String, dynamic>?> getLatestItemTemplateByBarcode(
    String barcode,
  ) => _dbHelper.getLatestItemTemplateByBarcode(barcode);

  Future<bool> itemExistsWithNameInHistory(
    String name,
    int historyId, {
    int? excludeItemId,
    String? excludePromotionId,
  }) => _dbHelper.itemExistsWithNameInHistory(
        name,
        historyId,
        excludeItemId: excludeItemId,
        excludePromotionId: excludePromotionId,
      );
  Future<bool> itemExistsWithNameInTitle(
    String name,
    int titleId, {
    int? excludeItemId,
    String? excludePromotionId,
  }) => _dbHelper.itemExistsWithNameInTitle(
        name,
        titleId,
        excludeItemId: excludeItemId,
        excludePromotionId: excludePromotionId,
      );

  Future<List<String>> getAllItemNamesInHistory(int historyId) =>
      _dbHelper.getAllItemNamesInHistory(historyId);
  Future<List<String>> getAllItemNamesInTitle(int titleId) =>
      _dbHelper.getAllItemNamesInTitle(titleId);

  Future<void> updateItem(int itemId, Map<String, dynamic> itemData) =>
      _dbHelper.updateItem(itemId, itemData);
  Future<void> insertItem(Map<String, dynamic> itemData) =>
      _dbHelper.insertItem(itemData);

  Future<int> updateItemPromotion(
    int itemId, {
    required int promotion,
    required String? promotionId,
  }) => _dbHelper.updateItemPromotion(
        itemId,
        promotion: promotion,
        promotionId: promotionId,
      );

  Future<bool> itemExistsWithBarcodeInHistory(String barcode, int historyId) =>
      _dbHelper.itemExistsWithBarcodeInHistory(barcode, historyId);
  Future<bool> itemExistsWithBarcodeInTitle(String barcode, int titleId) =>
      _dbHelper.itemExistsWithBarcodeInTitle(barcode, titleId);

  Future<List<Map<String, dynamic>>> getItemsForHistory(int historyId) =>
      _dbHelper.getItemsForHistory(historyId);
}
