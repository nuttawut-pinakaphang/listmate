import 'package:flutter/foundation.dart';
import 'package:listmate/repositories/promotion_repository.dart';

class PromotionListViewModel extends ChangeNotifier {
  PromotionListViewModel({PromotionRepository? promotionRepository})
    : _promotionRepository = promotionRepository ?? PromotionRepository();

  final PromotionRepository _promotionRepository;

  List<Map<String, dynamic>> _promotionGroups = [];
  bool _isLoading = true;
  bool _hasChanges = false;
  String _searchQuery = '';

  List<Map<String, dynamic>> get promotionGroups => _promotionGroups;
  List<Map<String, dynamic>> get displayPromotionGroups {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return List<Map<String, dynamic>>.from(_promotionGroups);
    return _promotionGroups
        .where((g) {
          final name = (g['name'] ?? '').toString().toLowerCase();
          return name.contains(q);
        })
        .toList();
  }

  bool get isLoading => _isLoading;
  bool get hasChanges => _hasChanges;

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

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
