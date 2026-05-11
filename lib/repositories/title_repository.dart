import 'package:listmate/services/database_helper.dart';

class TitleRepository {
  TitleRepository({DBHelper? dbHelper}) : _dbHelper = dbHelper ?? DBHelper();

  final DBHelper _dbHelper;

  Future<int> createNewTitle(String title) => _dbHelper.createNewTitle(title);
  Future<Map<String, dynamic>?> getTitleById(int titleId) =>
      _dbHelper.getTitleById(titleId);
  Future<String> findNextAvailableTitle(String title) =>
      _dbHelper.findNextAvailableTitle(title);
  Future<void> deleteListById(int id) => _dbHelper.deleteListById(id);
  Future<bool> historyTitleExists(String title) => _dbHelper.historyTitleExists(title);
  Future<void> updateTitleText(String oldTitle, String newTitle) =>
      _dbHelper.updateTitleText(oldTitle, newTitle);
  Future<void> updateTitleTextById(int id, String title) =>
      _dbHelper.updateTitleTextById(id, title);
}
