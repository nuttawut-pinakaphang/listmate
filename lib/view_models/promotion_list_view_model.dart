import 'package:flutter/foundation.dart';
import 'package:listmate/repositories/promotion_repository.dart';

class PromotionListViewModel extends ChangeNotifier {
  PromotionListViewModel({PromotionRepository? promotionRepository})
    : _promotionRepository = promotionRepository ?? PromotionRepository();

  final PromotionRepository _promotionRepository;

  List<Map<String, dynamic>> _promotionGroups = [];
  bool _isLoading = true;
  bool _hasChanges = false;

  List<Map<String, dynamic>> get promotionGroups => _promotionGroups;
  bool get isLoading => _isLoading;
  bool get hasChanges => _hasChanges;

  Future<void> loadGroups(int listId) async {
    _isLoading = true;
    notifyListeners();

    _promotionGroups = await _promotionRepository.getPromotionGroups(listId);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> deleteGroup({
    required int listId,
    required String groupId,
  }) async {
    await _promotionRepository.deletePromotionGroup(groupId);
    _hasChanges = true;
    await loadGroups(listId);
  }

  Future<void> reloadAfterEditor(int listId) async {
    _hasChanges = true;
    await loadGroups(listId);
  }
}
