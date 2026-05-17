import 'package:flutter/foundation.dart';
import 'package:listmate/repositories/promotion_repository.dart';

class PromotionListViewModel extends ChangeNotifier {
  PromotionListViewModel({PromotionRepository? promotionRepository})
    : _promotionRepository = promotionRepository ?? PromotionRepository();

  final PromotionRepository _promotionRepository;

  List<Map<String, dynamic>> _promotions = [];
  bool _isLoading = true;
  bool _hasChanges = false;
  String _searchQuery = '';

  List<Map<String, dynamic>> get promotions => _promotions;
  List<Map<String, dynamic>> get displayPromotions {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return List<Map<String, dynamic>>.from(_promotions);
    return _promotions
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

  Future<void> loadPromotions(int listId) async {
    _isLoading = true;
    notifyListeners();

    _promotions = await _promotionRepository.getPromotions(listId);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> deletePromotion({
    required int listId,
    required String promotionId,
  }) async {
    await _promotionRepository.deletePromotion(promotionId);
    _hasChanges = true;
    await loadPromotions(listId);
  }

  Future<void> reloadAfterEditor(int listId) async {
    _hasChanges = true;
    await loadPromotions(listId);
  }
}
