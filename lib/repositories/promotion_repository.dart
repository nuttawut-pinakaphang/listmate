import 'package:listmate/services/database_helper.dart';

class PromotionRepository {
  PromotionRepository({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  final DBHelper _dbHelper;

  Future<List<Map<String, dynamic>>> getPromotionGroups(int listId) =>
      _dbHelper.getPromotionGroups(listId);

  Future<List<Map<String, dynamic>>> getAllPromotionTypes() =>
      _dbHelper.getAllPromotionTypes();

  Future<List<Map<String, dynamic>>> getPromotionsByTypeId(int promoTypeId) =>
      _dbHelper.getPromotionsByTypeId(promoTypeId);

  Future<int?> getPromoIdForPromotionGroup(String promoGroupId) =>
      _dbHelper.getPromoIdForPromotionGroup(promoGroupId);

  Future<Map<String, dynamic>?> getPromotionGroupById(String promoGroupId) =>
      _dbHelper.getPromotionGroupById(promoGroupId);

  Future<String> getNextAvailablePromoGroupName(String baseName, int listId) =>
      _dbHelper.getNextAvailablePromoGroupName(baseName, listId);

  Future<void> createOrUpdatePromotionGroup({
    required String groupId,
    required int listId,
    required String name,
    required String type,
    int? selectedCatalogPromoId,
    String? catalogPromoLabel,
    String? conditionValue,
    String? displayName,
  }) =>
      _dbHelper.createOrUpdatePromotionGroup(
        groupId: groupId,
        listId: listId,
        name: name,
        type: type,
        selectedCatalogPromoId: selectedCatalogPromoId,
        catalogPromoLabel: catalogPromoLabel,
        conditionValue: conditionValue,
        displayName: displayName,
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
    int? historyId, {
    int? selectedCatalogPromoId,
    String? catalogPromoLabel,
    String? conditionValue,
  }) =>
      _dbHelper.savePromoItems(
        itemsInGroup,
        groupId,
        groupName,
        type,
        listId,
        historyId,
        selectedCatalogPromoId: selectedCatalogPromoId,
        catalogPromoLabel: catalogPromoLabel,
        conditionValue: conditionValue,
      );

  Future<void> deletePromotionGroup(String groupId) =>
      _dbHelper.deletePromotionGroup(groupId);
}
