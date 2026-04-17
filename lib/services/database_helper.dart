import 'package:listmate/models/discount_model.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:math';
import 'dart:developer';

class DBHelper {
  static Database? _db;
  static const String dbName = 'shopping.db';
  static const int dbVersion = 6;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await initDB();
    return _db!;
  }

  Future<Database> initDB() async {
    final path = join(await getDatabasesPath(), dbName);
    return await openDatabase(
      path,
      version: dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createTables,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE History ADD COLUMN net_total REAL DEFAULT 0',
          );
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE Items ADD COLUMN history_id INTEGER');
        }
        if (oldVersion < 4) {
          await db.execute(
            'ALTER TABLE Items ADD COLUMN promo_group_name TEXT',
          );
        }
        if (oldVersion < 5) {
          await db.execute('''
            CREATE TABLE PromotionGroups ( 
              promo_group_id TEXT PRIMARY KEY,
              list_id INTEGER NOT NULL,
              name TEXT,
              type TEXT,
              FOREIGN KEY (list_id) REFERENCES Title(title_Id) ON DELETE CASCADE
            )
          ''');

          await db.execute('ALTER TABLE Items RENAME TO Items_old');
          await db.execute('''
            CREATE TABLE Items (
              item_id INTEGER PRIMARY KEY AUTOINCREMENT, 
              title_Id INTEGER NOT NULL,
              history_id INTEGER,
              barcode TEXT,
              name TEXT NOT NULL,
              price REAL NOT NULL,
              quantity INTEGER NOT NULL,
              promotion INTEGER DEFAULT 0,
              promo_group_id TEXT, 
              is_checked_out INTEGER NOT NULL DEFAULT 0,
              FOREIGN KEY (title_Id) REFERENCES Title(title_Id) ON DELETE CASCADE,
              FOREIGN KEY (history_id) REFERENCES History(history_id) ON DELETE CASCADE,
              FOREIGN KEY (promo_group_id) REFERENCES PromotionGroups(promo_group_id) ON DELETE CASCADE
            )
          ''');

          await db.execute('''
            INSERT INTO Items (item_id, title_Id, history_id, barcode, name, price, quantity, promotion, promo_group_id)
            SELECT item_id, title_Id, history_id, barcode, name, price, quantity, promotion, promo_group
            FROM Items_old
          ''');

          await db.execute('DROP TABLE Items_old');
        }
        if (oldVersion < 6) {
          await db.execute(
            'ALTER TABLE Items ADD COLUMN promo_group_name TEXT',
          );
          await db.execute('ALTER TABLE Items ADD COLUMN promo_type TEXT');
        }
      },
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE Title ( 
        title_Id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        datetime TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE PromotionGroups ( 
        promo_group_id TEXT PRIMARY KEY,
        list_id INTEGER NOT NULL,
        name TEXT,
        type TEXT,
        FOREIGN KEY (list_id) REFERENCES Title(title_Id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE Items (
        item_id INTEGER PRIMARY KEY AUTOINCREMENT, 
        title_Id INTEGER NOT NULL,
        history_id INTEGER,
        barcode TEXT,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER NOT NULL,
        promotion INTEGER DEFAULT 0,
        promo_group_id TEXT,
        promo_group_name TEXT,
        promo_type TEXT,
        is_checked_out INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (title_Id) REFERENCES Title(title_Id) ON DELETE CASCADE,
        FOREIGN KEY (history_id) REFERENCES History(history_id) ON DELETE CASCADE,
        FOREIGN KEY (promo_group_id) REFERENCES PromotionGroups(promo_group_id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE History (
        history_id INTEGER PRIMARY KEY AUTOINCREMENT,
        title_Id INTEGER NOT NULL,
        title TEXT NOT NULL,
        total_before_discount REAL DEFAULT 0,
        total_discount REAL DEFAULT 0,
        net_total REAL DEFAULT 0,
        datetime TEXT NOT NULL,
        FOREIGN KEY (title_Id) REFERENCES Title(title_Id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE applied_discounts (
        applied_id INTEGER PRIMARY KEY AUTOINCREMENT,
        history_id INTEGER NOT NULL,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        FOREIGN KEY (history_id) REFERENCES History(history_id) ON DELETE CASCADE
      )
    ''');
  }

  Future<List<String>> getAllPromoGroupNames(int listId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'PromotionGroups',
      columns: ['name'],
      where: 'list_id = ?',
      whereArgs: [listId],
    );
    return List<String>.from(maps.map((map) => map['name'] as String));
  }

  Future<void> updateItemCheckoutStatus(int itemId, bool isCheckedOut) async {
    final db = await database;
    await db.update(
      'Items', // หรือชื่อตารางสินค้าของคุณ
      {'is_checked_out': isCheckedOut ? 1 : 0},
      where: 'item_id = ?',
      whereArgs: [itemId],
    );
  }

  Future<String> getNextAvailablePromoGroupName(
    String baseName,
    int listId,
  ) async {
    final List<String> allGroupNames = await getAllPromoGroupNames(listId);
    final nameSet = allGroupNames.toSet();

    if (!nameSet.contains(baseName)) {
      return baseName;
    }

    int suffix = 2;
    String nextName = '$baseName($suffix)';
    while (nameSet.contains(nextName)) {
      suffix++;
      nextName = '$baseName($suffix)';
    }
    return nextName;
  }

  Future<int> updateItemDetails(
    int itemId,
    Map<String, dynamic> itemData,
  ) async {
    final db = await database;
    final safeData = Map<String, dynamic>.from(itemData);
    safeData.remove('promotion');
    safeData.remove('promo_group_id');
    safeData.remove('item_id');
    safeData.remove('title_Id');
    safeData.remove('history_id');

    if (safeData.isEmpty) {
      return 0;
    }

    return await db.update(
      'Items',
      safeData,
      where: 'item_id = ?',
      whereArgs: [itemId],
    );
  }

  Future<int> updateItemPromotion(
    int itemId, {
    required int promotion,
    required String? promoGroup,
  }) async {
    final db = await database;
    return await db.update(
      'Items',
      {'promotion': promotion, 'promo_group_id': promoGroup},
      where: 'item_id = ?',
      whereArgs: [itemId],
    );
  }

  Future<int> updateItem(int itemId, Map<String, dynamic> itemData) async {
    final db = await database;
    return await db.update(
      'Items',
      itemData,
      where: 'item_id = ?',
      whereArgs: [itemId],
    );
  }

  Future<void> updateItemGroup({
    required String? oldPromoGroupId,
    required List<Map<String, dynamic>> itemsToSave,
    required String titleText,
  }) async {
    final db = await database;

    await db.transaction((txn) async {
      if (oldPromoGroupId != null && itemsToSave.isNotEmpty) {
        await txn.delete(
          'Items',
          where: 'promo_group_id = ? AND item_id != ?',
          whereArgs: [oldPromoGroupId, itemsToSave.first['item_id']],
        );
      }

      for (var item in itemsToSave) {
        if (item.containsKey('item_id') && item['item_id'] != null) {
          final itemId = item['item_id'];
          await txn.update(
            'Items',
            item,
            where: 'item_id = ?',
            whereArgs: [itemId],
          );
        } else {
          final titleId = await getOrCreateTitleId(titleText, txn: txn);
          item['title_Id'] = titleId;
          item.remove('id');

          item.remove('item_id');
          await txn.insert('Items', item);
        }
      }
    });
  }

  Future<int> createNewTitle(String titleText) async {
    final db = await database;
    return await db.insert('Title', {
      'title': titleText,
      'datetime': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateTitleTextById(int titleId, String newTitle) async {
    final db = await database;
    await db.update(
      'Title',
      {'title': newTitle},
      where: 'title_Id = ?',
      whereArgs: [titleId],
    );
  }

  //ดึงกลุ่มโปรโมชันทั้งหมดใน List
  Future<List<Map<String, dynamic>>> getPromotionGroups(int listId) async {
    final db = await database;
    return await db.query(
      'PromotionGroups',
      where: 'list_id = ?',
      whereArgs: [listId],
    );
  }

  //สร้างหรืออัปเดตกลุ่ม
  Future<void> createOrUpdatePromotionGroup({
    required String groupId,
    required int listId,
    required String name,
    required String type,
  }) async {
    final db = await database;
    await db.insert('PromotionGroups', {
      'promo_group_id': groupId,
      'list_id': listId,
      'name': name,
      'type': type,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  //ลบกลุ่ม
  Future<void> deletePromotionGroup(String groupId) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete(
        'Items',
        where: 'promo_group_id = ?',
        whereArgs: [groupId],
      );

      await txn.delete(
        'PromotionGroups',
        where: 'promo_group_id = ?',
        whereArgs: [groupId],
      );
    });
  }

  Future<void> updatePromoGroupDetails(
    String promoGroupId,
    String newGroupName,
    String newGroupType,
  ) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.update(
        'PromotionGroups',
        {'name': newGroupName, 'type': newGroupType},
        where: 'promo_group_id = ?',
        whereArgs: [promoGroupId],
      );

      await txn.update(
        'Items',
        {'promo_group_name': newGroupName, 'promo_type': newGroupType},
        where: 'promo_group_id = ?',
        whereArgs: [promoGroupId],
      );
    });
  }

  //บันทึกสินค้าทั้งหมดในกลุ่ม
  Future<void> savePromoItems(
    List<Map<String, dynamic>> items,
    String promoGroupId,
    String promoGroupName,
    String promoType,
    int titleId,
    int? historyId,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      String whereDelete = 'promo_group_id = ?';
      List<dynamic> whereArgsDelete = [promoGroupId];
      if (historyId != null) {
        whereDelete += ' AND history_id = ?';
        whereArgsDelete.add(historyId);
      } else {
        whereDelete += ' AND title_Id = ?';
        whereArgsDelete.add(titleId);
      }
      await txn.delete('Items', where: whereDelete, whereArgs: whereArgsDelete);

      for (final item in items) {
        final Map<String, dynamic> itemToSave = {
          'title_Id': titleId,
          'history_id': historyId,
          'barcode': item['barcode'],
          'name': item['name'],
          'price': item['price'],
          'quantity': item['quantity'],
          'promotion': 1,
          'promo_group_id': promoGroupId,
          'promo_group_name': promoGroupName,
          'promo_type': promoType,
        };

        if (item['item_id'] is int) {
          itemToSave['item_id'] = item['item_id'];
        }

        await txn.insert(
          'Items',
          itemToSave,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> insertHistoryWithDiscounts({
    required String titleText,
    required double totalBefore,
    required double totalDiscount,
    required List<Discount> discounts,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final titleId = await getOrCreateTitleId(titleText, txn: txn);
      final historyId = await txn.insert('History', {
        'title_Id': titleId,
        'title': titleText,
        'total_before_discount': totalBefore,
        'total_discount': totalDiscount,
        'net_total': totalBefore - totalDiscount,
        'datetime': DateTime.now().toIso8601String(),
      });
      for (final discount in discounts) {
        discount.historyId = historyId;
        await txn.insert('applied_discounts', discount.toMap());
      }
    });
  }

  Future<int> saveCurrentListToHistory({
    required int titleId,
    required String titleText,
    required double totalBefore,
    required double totalDiscount,
    required List<Discount> discounts,
  }) async {
    final db = await database;
    final currentItems = await db.query(
      'Items',
      where: 'title_Id = ? AND history_id IS NULL',
      whereArgs: [titleId],
    );

    if (currentItems.isEmpty) {
      return -1;
    }

    late int newHistoryId;
    await db.transaction((txn) async {
      newHistoryId = await txn.insert('History', {
        'title_Id': titleId,
        'title': titleText,
        'total_before_discount': totalBefore,
        'total_discount': totalDiscount,
        'net_total': totalBefore - totalDiscount,
        'datetime': DateTime.now().toIso8601String(),
      });

      for (final item in currentItems) {
        final newItem = Map<String, dynamic>.from(item);
        newItem.remove('item_id');
        newItem['history_id'] = newHistoryId;
        await txn.insert('Items', newItem);
      }

      for (final discount in discounts) {
        await txn.insert('applied_discounts', {
          'history_id': newHistoryId,
          'description': discount.description,
          'amount': discount.amount,
        });
      }
    });

    await db.delete(
      'Items',
      where: 'title_Id = ? AND history_id IS NULL',
      whereArgs: [titleId],
    );

    return newHistoryId;
  }

  Future<void> updateHistoryAndDiscounts({
    required int historyId,
    required double totalBefore,
    required double totalDiscount,
    required List<Discount> newDiscounts,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'History',
        {
          'total_before_discount': totalBefore,
          'total_discount': totalDiscount,
          'net_total': totalBefore - totalDiscount,
          'datetime': DateTime.now().toIso8601String(),
        },
        where: 'history_id = ?',
        whereArgs: [historyId],
      );

      await txn.delete(
        'applied_discounts',
        where: 'history_id = ?',
        whereArgs: [historyId],
      );

      for (final discount in newDiscounts) {
        await txn.insert('applied_discounts', {
          'history_id': historyId,
          'description': discount.description,
          'amount': discount.amount,
        });
      }
    });
  }

  Future<int> getOrCreateTitleId(
    String titleText, {
    DatabaseExecutor? txn,
  }) async {
    final executor = txn ?? await database;
    final result = await executor.query(
      'Title',
      columns: ['title_Id'],
      where: 'title = ?',
      whereArgs: [titleText],
      limit: 1,
    );
    if (result.isNotEmpty) {
      return result.first['title_Id'] as int;
    } else {
      return await executor.insert('Title', {
        'title': titleText,
        'datetime': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> updateTitleName(String oldTitle, String newTitle) async {
    final db = await database;
    await db.update(
      'Title',
      {'title': newTitle},
      where: 'title = ?',
      whereArgs: [oldTitle],
    );
  }

  Future<Map<String, dynamic>?> getItemByNameAndHistoryId(
    String name,
    int historyId,
  ) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: 'name = ? AND history_id = ?',
      whereArgs: [name, historyId],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return maps.first;
    }
    return null;
  }

  Future<int> countItemsWithSimilarNameInHistory(
    String baseName,
    int historyId,
  ) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM Items WHERE name LIKE ? AND history_id = ?',
      ['$baseName%', historyId],
    );
    int count = Sqflite.firstIntValue(result) ?? 0;
    return count;
  }

  Future<Map<String, dynamic>?> getItemByNameAndTitleId(
    String name,
    int titleId,
  ) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: 'name = ? AND title_id = ? AND history_id IS NULL',
      whereArgs: [name, titleId],
    );

    if (maps.isNotEmpty) {
      return maps.first;
    }
    return null;
  }

  Future<int> countItemsWithSimilarName(String baseName, int titleId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM Items WHERE name LIKE ? AND title_Id = ? AND history_id IS NULL',
      ['$baseName%', titleId],
    );
    int count = Sqflite.firstIntValue(result) ?? 0;
    return count;
  }

  Future<int> addNewItem({
    required int titleId,
    required String? barcode,
    required String name,
    required double price,
    required int quantity,
    required int promotion, // 1
    required String promoGroupId,
    required String promoGroupName,
    required String promoType,
    int? historyId,
  }) async {
    final db = await database;
    return await db.insert('Items', {
      'title_Id': titleId,
      'barcode': barcode,
      'name': name,
      'price': price,
      'quantity': quantity,
      'promotion': promotion,
      'promo_group_id': promoGroupId,
      'promo_group_name': promoGroupName,
      'promo_type': promoType,
      'history_id': historyId,
    });
  }

  Future<void> insertItem(Map<String, dynamic> itemData) async {
    final db = await database;
    await db.insert(
      'Items',
      itemData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Discount>> getDiscountsForHistory(int historyId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'applied_discounts',
      where: 'history_id = ?',
      whereArgs: [historyId],
    );

    return List.generate(maps.length, (i) {
      return Discount.fromMap(maps[i]);
    });
  }

  Future<int> deleteDiscountsForHistory(int historyId) async {
    final db = await database;
    return await db.delete(
      'applied_discounts',
      where: 'history_id = ?',
      whereArgs: [historyId],
    );
  }

  Future<void> saveItemToTitleId(
    int titleId,
    Map<String, dynamic> itemData,
  ) async {
    final db = await database;
    final Map<String, dynamic> newItemData = Map.from(itemData);
    newItemData['title_Id'] = titleId;
    newItemData.remove('item_id');

    await db.insert(
      'Items',
      newItemData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> saveItem({
    required String titleText,
    required Map<String, dynamic> itemData,
  }) async {
    final db = await database;
    final titleId = await getOrCreateTitleId(titleText, txn: db);
    itemData['title_Id'] = titleId;

    final existingItems = await db.query(
      'Items',
      where: 'title_Id = ? AND barcode = ?',
      whereArgs: [titleId, itemData['barcode']],
      limit: 1,
    );
    if (existingItems.isNotEmpty) {
      final existingItem = existingItems.first;
      final int existingId = existingItem['item_id'] as int;
      final int currentQuantity = existingItem['quantity'] as int;
      final int quantityToAdd = (itemData['quantity'] as int?) ?? 1;
      await db.update(
        'Items',
        {'quantity': currentQuantity + quantityToAdd},
        where: 'item_id = ?',
        whereArgs: [existingId],
      );
      return existingId;
    } else {
      return await db.insert('Items', itemData);
    }
  }

  Future<int> updateItemQuantity(int itemId, int newQuantity) async {
    final db = await database;
    return await db.update(
      'Items',
      {'quantity': newQuantity},
      where: 'item_id = ?',
      whereArgs: [itemId],
    );
  }

  Future<int> deleteItem(int itemId) async {
    final db = await database;
    return await db.delete('Items', where: 'item_id = ?', whereArgs: [itemId]);
  }

  // ‼️ คัดลอกไปวางทับของเดิมใน db.dart ‼️

  Future<List<Map<String, dynamic>>> getItemsByPromoGroup(
    String promoGroupId, {
    int? listId, // <-- เพิ่ม
    int? historyId, // <-- เพิ่ม
    int? excludeItemId,
  }) async {
    final db = await database;
    String whereClause = 'promo_group_id = ?';
    List<dynamic> whereArgs = [promoGroupId];

    // START: MODIFIED - เพิ่ม Logic การเลือกตาราง
    if (historyId != null) {
      whereClause += ' AND history_id = ?';
      whereArgs.add(historyId);
    } else if (listId != null) {
      whereClause += ' AND title_Id = ?';
      whereArgs.add(listId);
    }
    // END: MODIFIED

    if (excludeItemId != null) {
      whereClause += ' AND item_id != ?';
      whereArgs.add(excludeItemId);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'Items',
      where: whereClause,
      whereArgs: whereArgs,
    );
    return maps;
  }

  Future<int> deleteItemsByPromoGroup(String promoGroupId) async {
    final db = await database;
    return await db.delete(
      'Items',
      where: 'promo_group_id = ?',
      whereArgs: [promoGroupId],
    );
  }

  Future<List<Map<String, dynamic>>> getAllDataByTitle(String titleText) async {
    final db = await database;
    return await db.rawQuery(
      '''
      SELECT i.*, t.title 
      FROM Items i
      JOIN Title t ON i.title_Id = t.title_Id
      WHERE t.title = ?
      ''',
      [titleText],
    );
  }

  Future<Map<String, dynamic>?> getItemByBarcodeAndTitle(
    String barcode,
    String titleText,
  ) async {
    final db = await database;
    final List<Map<String, dynamic>> results = await db.rawQuery(
      '''
      SELECT i.* FROM Items i
      JOIN Title t ON i.title_Id = t.title_Id
      WHERE t.title = ? AND i.barcode = ?
      LIMIT 1
      ''',
      [titleText, barcode],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<Map<String, dynamic>?> getItemByBarcodeAndTitleId(
    String barcode,
    int titleId,
  ) async {
    final db = await database;
    final results = await db.query(
      'Items',
      where: 'title_Id = ? AND barcode = ?',
      whereArgs: [titleId, barcode],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<List<Map<String, dynamic>>> getAllDataByTitleId(int titleId) async {
    final db = await database;
    return await db.rawQuery(
      '''
      SELECT i.*, t.title 
      FROM Items i
      JOIN Title t ON i.title_Id = t.title_Id
      WHERE t.title_Id = ?
      ''',
      [titleId],
    );
  }

  Future<List<Map<String, dynamic>>> getAllHistoryRecords() async {
    final db = await database;
    return await db.query('History', orderBy: 'datetime DESC');
  }

  Future<void> deleteHistory(int historyId) async {
    final db = await database;
    await db.delete('History', where: 'history_id = ?', whereArgs: [historyId]);
  }

  Future<void> updateHistoryRecord({
    required int historyId,
    required double totalBefore,
    required double totalDiscount,
  }) async {
    final db = await database;
    await db.update(
      'History',
      {'total_before_discount': totalBefore, 'total_discount': totalDiscount},
      where: 'history_id = ?',
      whereArgs: [historyId],
    );
  }

  Future<List<Map<String, dynamic>>> getItemsForHistory(int historyId) async {
    final db = await database;
    return db.query('Items', where: 'history_id = ?', whereArgs: [historyId]);
  }

  Future<void> updateHistoryWithNewDiscounts({
    required int historyId,
    required double totalBefore,
    required double totalDiscount,
    required List<Discount> newDiscounts,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'applied_discounts',
        where: 'history_id = ?',
        whereArgs: [historyId],
      );

      for (final discount in newDiscounts) {
        await txn.insert('applied_discounts', {
          'history_id': historyId,
          'description': discount.description,
          'amount': discount.amount,
        });
      }

      await txn.update(
        'History',
        {'total_before_discount': totalBefore, 'total_discount': totalDiscount},
        where: 'history_id = ?',
        whereArgs: [historyId],
      );
    });
  }

  Future<bool> checkDuplicatePromoGroupName(
    String name,
    int listId,
    String? currentGroupIdToExclude,
  ) async {
    try {
      final db = await database;
      String whereClause = 'promo_group_name = ? AND title_id = ?';
      List<dynamic> whereArgs = [name, listId];

      if (currentGroupIdToExclude != null) {
        whereClause += ' AND promo_group_id != ?';
        whereArgs.add(currentGroupIdToExclude);
      }

      final result = await db.query(
        'items',
        where: whereClause,
        whereArgs: whereArgs,
        limit: 1,
      );

      return result.isNotEmpty;
    } catch (e) {
      print("Error checking duplicate group name: ${e.toString()}");
      return false;
    }
  }

  Future<bool> checkDuplicatePromoGroupNameInHistory(
    String name,
    int historyId,
    String? currentGroupIdToExclude,
  ) async {
    try {
      final db = await database;
      String whereClause = 'promo_group_name = ? AND history_id = ?';
      List<dynamic> whereArgs = [name, historyId];

      if (currentGroupIdToExclude != null) {
        whereClause += ' AND promo_group_id != ?';
        whereArgs.add(currentGroupIdToExclude);
      }

      final result = await db.query(
        'items',
        where: whereClause,
        whereArgs: whereArgs,
        limit: 1,
      );

      return result.isNotEmpty;
    } catch (e) {
      print("Error checking duplicate group name in HISTORY: ${e.toString()}");
      return false;
    }
  }

  Future<void> updatePromoGroupInfo(
    String promoGroupId,
    String newGroupName,
    String newPromoType,
    int titleId,
  ) async {
    try {
      final db = await database;
      await db.update(
        'items',
        {'promo_group_name': newGroupName, 'promo_type': newPromoType},
        where: 'promo_group_id = ? AND title_id = ?',
        whereArgs: [promoGroupId, titleId],
      );
    } catch (e) {
      print("Error updating promo group info:${e.toString()}");
      rethrow;
    }
  }

  Future<void> updatePromoGroupInfoInHistory(
    String promoGroupId,
    String newGroupName,
    String newPromoType,
    int historyId,
  ) async {
    try {
      final db = await database;
      await db.update(
        'items',
        {'promo_group_name': newGroupName, 'promo_type': newPromoType},
        where: 'promo_group_id = ? AND history_id = ?', // <-- ใช้ history_id
        whereArgs: [promoGroupId, historyId],
      );
    } catch (e) {
      print("Error updating promo group info in HISTORY: ${e.toString()}");
      rethrow;
    }
  }

  //ฟังก์ชันสำหรับเช็กชื่อกลุ่มโปรโมชันซ้ำ (เฉพาะใน List เดียวกัน)
  Future<bool> checkPromoGroupNameExists(
    String groupName,
    int listId,
    String currentGroupId,
  ) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'PromotionGroups',
      where: 'name = ? AND list_id = ? AND promo_group_id != ?',
      whereArgs: [groupName, listId, currentGroupId],
      limit: 1,
    );
    return maps.isNotEmpty;
  }

  Future<bool> itemExistsAsNonPromo(
    String name,
    int titleId, {
    int? excludeItemId,
  }) async {
    final db = await database;
    String whereClause =
        'name = ? AND title_Id = ? AND (promotion = 0 OR promotion IS NULL)';
    List<dynamic> whereArgs = [name, titleId];

    if (excludeItemId != null) {
      whereClause += ' AND item_id != ?';
      whereArgs.add(excludeItemId);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'items',
      where: whereClause,
      whereArgs: whereArgs,
      limit: 1,
    );
    return maps.isNotEmpty;
  }

  //ตรวจสอบชื่อซ้ำใน title_Id
  Future<bool> itemExistsWithNameInTitle(
    String name,
    int titleId, {
    int? excludeItemId,
    String? excludeGroupId,
  }) async {
    final db = await database;
    String whereClause = 'name = ? AND title_Id = ? AND history_id IS NULL';
    List<dynamic> whereArgs = [name, titleId];

    if (excludeItemId != null) {
      whereClause += ' AND item_id != ?';
      whereArgs.add(excludeItemId);
    }
    if (excludeGroupId != null) {
      whereClause += ' AND (promo_group_id != ? OR promo_group_id IS NULL)';
      whereArgs.add(excludeGroupId);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'items',
      where: whereClause,
      whereArgs: whereArgs,
      limit: 1,
    );
    return maps.isNotEmpty;
  }

  Future<bool> itemExistsWithNameInHistory(
    String name,
    int historyId, {
    int? excludeItemId,
    String? excludeGroupId,
  }) async {
    final db = await database;
    String whereClause = 'name = ? AND history_id = ?';
    List<dynamic> whereArgs = [name, historyId];

    if (excludeItemId != null) {
      whereClause += ' AND item_id != ?';
      whereArgs.add(excludeItemId);
    }
    if (excludeGroupId != null) {
      whereClause += ' AND (promo_group_id != ? OR promo_group_id IS NULL)';
      whereArgs.add(excludeGroupId);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'items',
      where: whereClause,
      whereArgs: whereArgs,
      limit: 1,
    );
    return maps.isNotEmpty;
  }

  Future<List<String>> getAllItemNamesInTitle(int titleId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'items',
      columns: ['name'],
      where: 'title_Id = ?',
      whereArgs: [titleId],
    );
    return List<String>.from(maps.map((map) => map['name']));
  }

  Future<List<String>> getAllItemNamesInHistory(int historyId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'items',
      columns: ['name'],
      where: 'history_id = ?',
      whereArgs: [historyId],
    );
    return List<String>.from(maps.map((map) => map['name']));
  }

  Future<bool> historyTitleExists(String title) async {
    final db = await database;
    final result = await db.query(
      'History',
      where: 'title = ?',
      whereArgs: [title],
      limit: 1,
    );
    return result.isNotEmpty;
  }

  Future<void> updateTitleText(String oldTitle, String newTitle) async {
    final db = await database;
    await db.update(
      'Title',
      {'title': newTitle},
      where: 'title = ?',
      whereArgs: [oldTitle],
    );
  }

  Future<String> findNextAvailableTitle(String baseTitle) async {
    final db = await database;
    final results = await db.query(
      'History',
      columns: ['title'],
      where: 'title LIKE ?',
      whereArgs: ['$baseTitle%'],
    );

    final existingTitles = results.map((row) => row['title'] as String).toSet();

    if (!existingTitles.contains(baseTitle)) {
      return baseTitle;
    }

    int counter = 2;
    while (true) {
      String newTitle = '$baseTitle ($counter)';
      if (!existingTitles.contains(newTitle)) {
        return newTitle;
      }
      counter++;
    }
  }

  Future<bool> itemExistsWithBarcodeInTitle(String barcode, int titleId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM Items WHERE barcode = ? AND title_Id = ? AND history_id IS NULL',
      [barcode, titleId],
    );

    int? count = Sqflite.firstIntValue(result);
    return count != null && count > 0;
  }

  Future<bool> itemExistsWithBarcodeInHistory(
    String barcode,
    int historyId,
  ) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM Items WHERE barcode = ? AND history_id = ?',
      [barcode, historyId],
    );
    int? count = Sqflite.firstIntValue(result);
    return count != null && count > 0;
  }

  Future<void> deleteListById(int titleId) async {
    final db = await database;
    await db.delete('Title', where: 'title_Id = ?', whereArgs: [titleId]);
  }

  Future<Map<String, dynamic>?> getItemByBarcodeAndHistoryId(
    String barcode,
    int historyId,
  ) async {
    final db = await database;
    final results = await db.query(
      'Items',
      where: 'history_id = ? AND barcode = ?',
      whereArgs: [historyId, barcode],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<void> resetDatabase() async {
    final path = join(await getDatabasesPath(), dbName);
    await deleteDatabase(path);
    _db = null;
    await database;
  }
}
