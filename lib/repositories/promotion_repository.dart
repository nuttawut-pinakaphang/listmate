import 'package:listmate/services/database_helper.dart';

class PromotionRepository {
  PromotionRepository({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  final DBHelper _dbHelper;

  Future<List<Map<String, dynamic>>> getPromotions(int listId) =>
      _dbHelper.getPromotions(listId);

  Future<List<Map<String, dynamic>>> getAllPromotionTypes() =>
      _dbHelper.getAllPromotionTypes();

  Future<List<Map<String, dynamic>>> getPromotionsByTypeId(int promoTypeId) =>
      _dbHelper.getPromotionsByTypeId(promoTypeId);

  Future<int?> getPromoIdForPromotion(String promotionId) =>
      _dbHelper.getPromoIdForPromotion(promotionId);

  Future<Map<String, dynamic>?> getPromotionById(String promotionId) =>
      _dbHelper.getPromotionById(promotionId);

  Future<String> getNextAvailablePromotionName(String baseName, int listId) =>
      _dbHelper.getNextAvailablePromotionName(baseName, listId);

  Future<void> createOrUpdatePromotion({
    required String promotionId,
    required int listId,
    required String name,
    required String type,
    int? selectedCatalogPromoId,
    String? catalogPromoLabel,
    String? conditionValue,
    String? displayName,
  }) =>
      _dbHelper.createOrUpdatePromotion(
        promotionId: promotionId,
        listId: listId,
        name: name,
        type: type,
        selectedCatalogPromoId: selectedCatalogPromoId,
        catalogPromoLabel: catalogPromoLabel,
        conditionValue: conditionValue,
        displayName: displayName,
      );

  Future<bool> checkDuplicatePromotionNameInHistory(
    String promotionName,
    int historyId,
    String currentPromotionId,
  ) =>
      _dbHelper.checkDuplicatePromotionNameInHistory(
        promotionName,
        historyId,
        currentPromotionId,
      );

  Future<bool> checkDuplicatePromotionName(
    String promotionName,
    int listId,
    String currentPromotionId,
  ) =>
      _dbHelper.checkDuplicatePromotionName(promotionName, listId, currentPromotionId);

  Future<void> savePromotionItems(
    List<Map<String, dynamic>> items,
    String promotionId,
    String promotionName,
    String type,
    int listId,
    int? historyId, {
    int? selectedCatalogPromoId,
    String? catalogPromoLabel,
    String? conditionValue,
  }) =>
      _dbHelper.savePromotionItems(
        items,
        promotionId,
        promotionName,
        type,
        listId,
        historyId,
        selectedCatalogPromoId: selectedCatalogPromoId,
        catalogPromoLabel: catalogPromoLabel,
        conditionValue: conditionValue,
      );

  Future<void> deletePromotion(String promotionId) =>
      _dbHelper.deletePromotion(promotionId);
}
