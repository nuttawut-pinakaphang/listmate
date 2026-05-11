import 'package:listmate/models/discount_model.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static Database? _db;
  static const String dbName = 'shopping.db';
  static const int dbVersion = 11;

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
        if (oldVersion < 7) {
          await _migrateToV7(db);
        }
        if (oldVersion < 8) {
          await _migrateToV8(db);
        }
        if (oldVersion < 9) {
          await _migrateToV9(db);
        }
        if (oldVersion < 10) {
          await _migrateToV10(db);
        }
        if (oldVersion < 11) {
          await db.execute(
            'ALTER TABLE History ADD COLUMN is_pending INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await _createV7Tables(db);
  }

  Future<void> _createV7Tables(Database db) async {
    await db.execute('''
      CREATE TABLE Title (
        title_id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        datetime TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE Promotion_Types (
        promo_type_id INTEGER PRIMARY KEY AUTOINCREMENT,
        promo_type_name TEXT NOT NULL,
        description TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE Promotions (
        promo_id INTEGER PRIMARY KEY AUTOINCREMENT,
        promo_name TEXT NOT NULL,
        description TEXT NOT NULL,
        promo_type_id INTEGER NOT NULL,
        FOREIGN KEY (promo_type_id) REFERENCES Promotion_Types(promo_type_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE History (
        history_id INTEGER PRIMARY KEY AUTOINCREMENT,
        title_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        total_before_discount REAL DEFAULT 0,
        total_discount REAL DEFAULT 0,
        net_total REAL DEFAULT 0,
        datetime TEXT NOT NULL,
        is_pending INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (title_id) REFERENCES Title(title_id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE Promotion_Groups (
        promo_group_id TEXT PRIMARY KEY,
        list_id INTEGER NOT NULL,
        promo_group_name TEXT,
        display_name TEXT NOT NULL DEFAULT '',
        condition_value TEXT NOT NULL DEFAULT '',
        promo_id INTEGER NOT NULL,
        FOREIGN KEY (list_id) REFERENCES Title(title_id) ON DELETE CASCADE,
        FOREIGN KEY (promo_id) REFERENCES Promotions(promo_id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE Items (
        item_id INTEGER PRIMARY KEY AUTOINCREMENT,
        title_id INTEGER NOT NULL,
        history_id INTEGER,
        barcode TEXT,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER NOT NULL,
        is_checked_out INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (title_id) REFERENCES Title(title_id) ON DELETE CASCADE,
        FOREIGN KEY (history_id) REFERENCES History(history_id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE Item_Promotion_Mapping (
        item_id INTEGER NOT NULL PRIMARY KEY,
        promo_group_id TEXT NOT NULL,
        FOREIGN KEY (item_id) REFERENCES Items(item_id) ON DELETE CASCADE,
        FOREIGN KEY (promo_group_id) REFERENCES Promotion_Groups(promo_group_id) ON DELETE CASCADE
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
    await _seedSamplePromotionTypesAndPromotions(db);
  }

  //ประเภท และโปร
  Future<void> _seedSamplePromotionTypesAndPromotions(Database db) async {
    const typeRows = <List<Object>>[
      [1, 'ลดราคา', 'โปรโมชันลดราคา'],
      [2, 'ราคาพิเศษ', 'โปรโมชันราคาพิเศษ'],
      [3, 'ซื้อแถม/รับฟรี', 'โปรโมชันซื้อแถม/รับฟรี'],
      [4, 'ลดทั้งบิล', 'โปรโมชันลดราคาทั้งบิล'],
    ];
    for (final r in typeRows) {
      await db.rawInsert(
        'INSERT OR IGNORE INTO Promotion_Types (promo_type_id, promo_type_name, description) VALUES (?, ?, ?)',
        r,
      );
    }

    const promoRows = <List<Object>>[
      // เดี่ยว - ลดราคา
      [1101, 'ลดราคา', '-', 1],
      [1102, 'ลดราคาเมื่อซื้อครบจำนวน', '-', 1],
      [1103, 'ลดราคาเมื่อซื้อครบมูลค่า', '-', 1],
      // เดี่ยว - ราคาพิเศษ
      [1201, 'ราคาพิเศษ', '-', 2],
      [1202, 'ชิ้นที่ถัดไปราคาพิเศษ', '-', 2],
      [1203, 'ซื้อครบจำนวนแล้วได้ราคาพิเศษ', '-', 2],
      [1204, 'ซื้อครบมูลค่าแล้วได้ราคาพิเศษ', '-', 2],
      // เดี่ยว - ซื้อแถม
      [1300, 'ซื้อ 1 แถม 1', '-', 3],
      [1301, 'ซื้อครบจำนวนแถมสินค้า', '-', 3],
      [1302, 'ซื้อครบมูลค่าแถมสินค้า', '-', 3],
      // กลุ่ม - ลดราคา
      [2101, 'ลดราคาเมื่อซื้อครบจำนวน', '-', 1],
      [2102, 'ลดราคาเมื่อซื้อครบมูลค่า', '-', 1],
      // กลุ่ม - ราคาพิเศษ
      [2201, 'ชิ้นที่ถัดไปราคาพิเศษ', '-', 2], //G
      [2202, 'ซื้อครบจำนวนแล้วได้ราคาพิเศษ', '-', 2], //G
      [2203, 'ซื้อครบมูลค่าแล้วได้ราคาพิเศษ', '-', 2], //G
      [2204, 'ซื้อเป็นเซตราคาพิเศษ', '-', 2],
      // กลุ่ม - ซื้อแถม
      [2300, 'ซื้อ 1 แถม 1', '-', 3], //G
      [2301, 'ซื้อครบจำนวนแถมสินค้า', '-', 3], //G
      [2302, 'ซื้อครบมูลค่าแถมสินค้า', '-', 3], //G
      [2303, 'ซื้อสินค้า A แถมสินค้า B', '-', 3], //
      [2304, 'ซื้อคละครบจำนวนแถมสินค้า', '-', 3], //
      // ทั้งบิล
      [3401, 'ลดทั้งบิล (บาท)', '-', 4],
      [3402, 'ลดทั้งบิล (%)', '-', 4],
      [3403, 'ลดทั้งบิลเมื่อซื้อครบมูลค่า', '-', 4],
      [3404, 'ลดทั้งบิลเมื่อซื้อครบจำนวน', '-', 4],
    ];
    for (final r in promoRows) {
      await db.rawInsert(
        'INSERT OR IGNORE INTO Promotions (promo_id, promo_name, description, promo_type_id) VALUES (?, ?, ?, ?)',
        r,
      );
    }
  }

  Future<void> _migrateToV7(Database db) async {
    await db.execute('PRAGMA foreign_keys = OFF');

    List<Map<String, dynamic>> titles;
    List<Map<String, dynamic>> items;
    List<Map<String, dynamic>> histories;
    List<Map<String, dynamic>> pgroups;
    List<Map<String, dynamic>> discounts;

    try {
      titles = await db.rawQuery('SELECT * FROM Title');
    } catch (_) {
      titles = [];
    }
    try {
      items = await db.rawQuery('SELECT * FROM Items');
    } catch (_) {
      items = [];
    }
    try {
      histories = await db.rawQuery('SELECT * FROM History');
    } catch (_) {
      histories = [];
    }
    try {
      pgroups = await db.rawQuery('SELECT * FROM PromotionGroups');
    } catch (_) {
      pgroups = [];
    }
    try {
      discounts = await db.rawQuery('SELECT * FROM applied_discounts');
    } catch (_) {
      discounts = [];
    }

    await db.execute('DROP TABLE IF EXISTS applied_discounts');
    await db.execute('DROP TABLE IF EXISTS Item_Promotion_Mapping');
    await db.execute('DROP TABLE IF EXISTS Items');
    await db.execute('DROP TABLE IF EXISTS Promotion_Groups');
    await db.execute('DROP TABLE IF EXISTS Promotions');
    await db.execute('DROP TABLE IF EXISTS Promotion_Types');
    await db.execute('DROP TABLE IF EXISTS PromotionGroups');
    await db.execute('DROP TABLE IF EXISTS History');
    await db.execute('DROP TABLE IF EXISTS Title');

    await _createV7Tables(db);

    for (final r in titles) {
      final id = r['title_Id'] ?? r['title_id'];
      await db.insert('Title', {
        'title_id': id,
        'title': r['title'],
        'datetime': r['datetime'],
      });
    }

    final typeNames = <String>{};
    for (final g in pgroups) {
      final t = g['type'] as String?;
      if (t != null && t.trim().isNotEmpty) typeNames.add(t.trim());
    }
    for (final it in items) {
      if (_intFromDb(it['promotion']) == 1) {
        final t = it['promo_type'] as String?;
        if (t != null && t.trim().isNotEmpty) typeNames.add(t.trim());
      }
    }

    final typeNameToId = <String, int>{};
    final existingTypes = await db.query('Promotion_Types');
    for (final r in existingTypes) {
      typeNameToId[r['promo_type_name'] as String] = r['promo_type_id'] as int;
    }
    for (final tn in typeNames) {
      if (typeNameToId.containsKey(tn)) continue;
      final newId = await db.insert('Promotion_Types', {
        'promo_type_name': tn,
        'description': tn,
      });
      typeNameToId[tn] = newId;
    }

    int resolveTypeId(String? typeStr) {
      final s = (typeStr ?? '').trim();
      if (s.isEmpty) return typeNameToId['1 แถม 1']!;
      return typeNameToId[s] ?? typeNameToId['อื่นๆ']!;
    }

    final knownGroupIds = pgroups
        .map((g) => g['promo_group_id'] as String?)
        .whereType<String>()
        .toSet();

    final groupIdToPromoId = <String, int>{};
    for (final g in pgroups) {
      final gid = g['promo_group_id'] as String;
      final name = (g['name'] as String?)?.trim().isNotEmpty == true
          ? g['name'] as String
          : 'โปรโมชัน';
      final typeStr = g['type'] as String?;
      final pid = await db.insert('Promotions', {
        'promo_name': name,
        'description': (typeStr ?? '').trim().isEmpty ? name : typeStr!,
        'promo_type_id': resolveTypeId(typeStr),
      });
      groupIdToPromoId[gid] = pid;
    }

    for (final g in pgroups) {
      await db.insert('Promotion_Groups', {
        'promo_group_id': g['promo_group_id'],
        'list_id': g['list_id'],
        'promo_group_name': (g['name'] as String?) ?? '',
        'promo_id': groupIdToPromoId[g['promo_group_id'] as String],
      });
    }

    for (final h in histories) {
      await db.insert('History', {
        'history_id': h['history_id'],
        'title_id': h['title_Id'] ?? h['title_id'],
        'title': h['title'],
        'total_before_discount': h['total_before_discount'],
        'total_discount': h['total_discount'],
        'net_total': h['net_total'],
        'datetime': h['datetime'],
      });
    }

    for (final it in items) {
      await db.insert('Items', {
        'item_id': it['item_id'],
        'title_id': it['title_Id'] ?? it['title_id'],
        'history_id': it['history_id'],
        'barcode': it['barcode'],
        'name': it['name'],
        'price': it['price'],
        'quantity': it['quantity'],
        'is_checked_out': it['is_checked_out'] ?? 0,
      });
    }

    for (final it in items) {
      if (_intFromDb(it['promotion']) != 1) continue;
      final pgid = it['promo_group_id'] as String?;
      if (pgid == null || pgid.isEmpty) continue;
      if (!knownGroupIds.contains(pgid)) continue;
      await db.insert('Item_Promotion_Mapping', {
        'item_id': it['item_id'],
        'promo_group_id': pgid,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    for (final d in discounts) {
      await db.insert('applied_discounts', {
        'applied_id': d['applied_id'],
        'history_id': d['history_id'],
        'description': d['description'],
        'amount': d['amount'],
      });
    }

    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _migrateToV8(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(Promotion_Groups)');
    final columnNames = columns
        .map((c) => (c['name'] as String?) ?? '')
        .where((name) => name.isNotEmpty)
        .toSet();

    if (!columnNames.contains('display_name')) {
      await db.execute(
        "ALTER TABLE Promotion_Groups ADD COLUMN display_name TEXT NOT NULL DEFAULT ''",
      );
    }
    if (!columnNames.contains('condition_value')) {
      await db.execute(
        "ALTER TABLE Promotion_Groups ADD COLUMN condition_value TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  Future<void> _migrateToV9(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(Items)');
    final columnNames = columns
        .map((c) => (c['name'] as String?) ?? '')
        .where((name) => name.isNotEmpty)
        .toSet();

    if (!columnNames.contains('promo_id')) {
      await db.execute('ALTER TABLE Items ADD COLUMN promo_id INTEGER');
    }
    if (!columnNames.contains('condition_value')) {
      await db.execute('ALTER TABLE Items ADD COLUMN condition_value TEXT');
    }
    if (!columnNames.contains('promo_display_name')) {
      await db.execute('ALTER TABLE Items ADD COLUMN promo_display_name TEXT');
    }
  }

  /// Drops per-row promo catalog columns from Items (promotions are group-only).
  Future<void> _migrateToV10(Database db) async {
    await db.execute('PRAGMA foreign_keys = OFF');
    await db.transaction((txn) async {
      await txn.execute('''
        CREATE TABLE Items_new (
          item_id INTEGER PRIMARY KEY AUTOINCREMENT,
          title_id INTEGER NOT NULL,
          history_id INTEGER,
          barcode TEXT,
          name TEXT NOT NULL,
          price REAL NOT NULL,
          quantity INTEGER NOT NULL,
          is_checked_out INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (title_id) REFERENCES Title(title_id) ON DELETE CASCADE,
          FOREIGN KEY (history_id) REFERENCES History(history_id) ON DELETE CASCADE
        )
      ''');
      await txn.execute('''
        INSERT INTO Items_new (
          item_id, title_id, history_id, barcode, name, price, quantity, is_checked_out
        )
        SELECT item_id, title_id, history_id, barcode, name, price, quantity, is_checked_out
        FROM Items
      ''');
      await txn.execute('DROP TABLE Items');
      await txn.execute('ALTER TABLE Items_new RENAME TO Items');
    });
    await db.execute('PRAGMA foreign_keys = ON');
  }

  int _intFromDb(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  Map<String, dynamic> _stripItemToBaseColumns(Map<String, dynamic> item) {
    return {
      if (item.containsKey('barcode')) 'barcode': item['barcode'],
      'name': item['name'],
      'price': item['price'],
      'quantity': item['quantity'],
      'is_checked_out': item['is_checked_out'] ?? 0,
    };
  }

  Future<int> _getPromoTypeIdByName(DatabaseExecutor ex, String name) async {
    final rows = await ex.query(
      'Promotion_Types',
      columns: ['promo_type_id'],
      where: 'promo_type_name = ?',
      whereArgs: [name],
      limit: 1,
    );
    if (rows.isNotEmpty) return rows.first['promo_type_id'] as int;
    throw StateError('Unknown promotion type: $name');
  }

  String _promotionDescriptionForSave(String type, String? catalogPromoLabel) {
    final label = catalogPromoLabel?.trim();
    if (label == null || label.isEmpty) return type;
    return '$type | $label';
  }

  String _promotionNameForSave(String fallbackName, String? catalogPromoLabel) {
    final label = catalogPromoLabel?.trim();
    if (label == null || label.isEmpty) return fallbackName;
    return label;
  }

  static const String _sqlItemsHydratedFrom = '''
    FROM Items i
    LEFT JOIN Item_Promotion_Mapping m ON m.item_id = i.item_id
    LEFT JOIN Promotion_Groups g ON g.promo_group_id = m.promo_group_id
    LEFT JOIN Promotions pr ON pr.promo_id = g.promo_id
    LEFT JOIN Promotion_Types pt ON pt.promo_type_id = pr.promo_type_id
  ''';

  static const String _sqlItemsHydratedSelect =
      '''
    SELECT
      i.item_id,
      i.title_id,
      i.history_id,
      i.barcode,
      i.name,
      i.price,
      i.quantity,
      i.is_checked_out,
      CASE WHEN m.item_id IS NOT NULL THEN 1 ELSE 0 END AS promotion,
      m.promo_group_id AS promo_group_id,
      g.promo_group_name AS promo_group_name,
      COALESCE(g.display_name, '') AS promo_group_display_name,
      COALESCE(pr.promo_name, '') AS promo_name,
      COALESCE(pt.promo_type_name, '') AS promo_type
    $_sqlItemsHydratedFrom
  ''';

  static const String _sqlItemsHydratedSelectWithTitle = '''
    SELECT
      i.item_id,
      i.title_id,
      i.history_id,
      i.barcode,
      i.name,
      i.price,
      i.quantity,
      i.is_checked_out,
      CASE WHEN m.item_id IS NOT NULL THEN 1 ELSE 0 END AS promotion,
      m.promo_group_id AS promo_group_id,
      g.promo_group_name AS promo_group_name,
      COALESCE(g.display_name, '') AS promo_group_display_name,
      COALESCE(pr.promo_name, '') AS promo_name,
      COALESCE(pt.promo_type_name, '') AS promo_type,
      t.title AS title
    FROM Items i
    LEFT JOIN Item_Promotion_Mapping m ON m.item_id = i.item_id
    LEFT JOIN Promotion_Groups g ON g.promo_group_id = m.promo_group_id
    LEFT JOIN Promotions pr ON pr.promo_id = g.promo_id
    LEFT JOIN Promotion_Types pt ON pt.promo_type_id = pr.promo_type_id
    JOIN Title t ON i.title_id = t.title_id
  ''';

  Future<List<String>> getAllPromoGroupNames(int listId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Promotion_Groups',
      columns: ['promo_group_name'],
      where: 'list_id = ?',
      whereArgs: [listId],
    );
    return List<String>.from(
      maps.map((map) => map['promo_group_name'] as String),
    );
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
    safeData.remove('title_id');
    safeData.remove('history_id');
    safeData.remove('promo_group_name');
    safeData.remove('promo_type');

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
    if (promotion == 1 && promoGroup != null && promoGroup.isNotEmpty) {
      await db.insert('Item_Promotion_Mapping', {
        'item_id': itemId,
        'promo_group_id': promoGroup,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return 1;
    }
    await db.delete(
      'Item_Promotion_Mapping',
      where: 'item_id = ?',
      whereArgs: [itemId],
    );
    return 1;
  }

  Future<int> updateItem(int itemId, Map<String, dynamic> itemData) async {
    final db = await database;
    final data = Map<String, dynamic>.from(itemData);
    data.remove('promotion');
    data.remove('promo_group_id');
    data.remove('promo_group_name');
    data.remove('promo_name');
    data.remove('promo_type');
    return await db.update(
      'Items',
      data,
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
        final ex = await txn.rawQuery(
          '''
          SELECT i.item_id FROM Items i
          INNER JOIN Item_Promotion_Mapping m ON m.item_id = i.item_id
          WHERE m.promo_group_id = ? AND i.item_id != ?
          ''',
          [oldPromoGroupId, itemsToSave.first['item_id']],
        );
        for (final r in ex) {
          await txn.delete(
            'Items',
            where: 'item_id = ?',
            whereArgs: [r['item_id']],
          );
        }
      }

      for (var item in itemsToSave) {
        if (item.containsKey('item_id') && item['item_id'] != null) {
          final itemId = item['item_id'];
          final row = _stripItemToBaseColumns(item);
          await txn.update(
            'Items',
            row,
            where: 'item_id = ?',
            whereArgs: [itemId],
          );
        } else {
          final titleId = await getOrCreateTitleId(titleText, txn: txn);
          final ins = _stripItemToBaseColumns(item);
          ins['title_id'] = titleId;
          ins['history_id'] = item['history_id'];
          await txn.insert('Items', ins);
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
      where: 'title_id = ?',
      whereArgs: [titleId],
    );
  }

  Future<List<Map<String, dynamic>>> getAllPromotionTypes() async {
    final db = await database;
    return db.query('Promotion_Types', orderBy: 'promo_type_id ASC');
  }

  Future<List<Map<String, dynamic>>> getPromotionsByTypeId(
    int promoTypeId,
  ) async {
    final db = await database;
    return db.query(
      'Promotions',
      where: 'promo_type_id = ?',
      whereArgs: [promoTypeId],
      orderBy: 'promo_id ASC',
    );
  }

  Future<int?> getPromoIdForPromotionGroup(String promoGroupId) async {
    final db = await database;
    final r = await db.query(
      'Promotion_Groups',
      columns: ['promo_id'],
      where: 'promo_group_id = ?',
      whereArgs: [promoGroupId],
      limit: 1,
    );
    if (r.isEmpty) return null;
    return r.first['promo_id'] as int?;
  }

  Future<Map<String, dynamic>?> getPromotionGroupById(
    String promoGroupId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'Promotion_Groups',
      where: 'promo_group_id = ?',
      whereArgs: [promoGroupId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  //ดึงกลุ่มโปรโมชันทั้งหมดใน List
  Future<List<Map<String, dynamic>>> getPromotionGroups(int listId) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT
        g.*,
        g.promo_group_name AS name,
        COALESCE(pr.promo_name, '') AS promo_name,
        COALESCE(pt.promo_type_name, '') AS type,
        COUNT(DISTINCT m.item_id) AS item_count
      FROM Promotion_Groups g
      LEFT JOIN Promotions pr ON pr.promo_id = g.promo_id
      LEFT JOIN Promotion_Types pt ON pt.promo_type_id = pr.promo_type_id
      LEFT JOIN Item_Promotion_Mapping m ON m.promo_group_id = g.promo_group_id
      WHERE g.list_id = ?
      GROUP BY g.promo_group_id
      ''',
      [listId],
    );
    return rows;
  }

  //สร้างหรืออัปเดตกลุ่ม
  Future<void> createOrUpdatePromotionGroup({
    required String groupId,
    required int listId,
    required String name,
    required String type,
    int? selectedCatalogPromoId,
    String? catalogPromoLabel,
    String? conditionValue,
    String? displayName,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final existing = await txn.query(
        'Promotion_Groups',
        columns: ['promo_group_id'],
        where: 'promo_group_id = ?',
        whereArgs: [groupId],
        limit: 1,
      );
      final promoId = selectedCatalogPromoId;

      // Keep legacy flow: moving item to promo can happen before promo selection.
      // In that case, defer group row creation until Save passes selected promo.
      if (promoId == null) {
        return;
      }

      final resolvedDisplayName = (displayName ?? '').trim();

      if (existing.isNotEmpty) {
        final updateData = <String, Object?>{
          'list_id': listId,
          'promo_group_name': name,
          'promo_id': promoId,
          'display_name': resolvedDisplayName,
        };
        if (conditionValue != null) {
          updateData['condition_value'] = conditionValue;
        }
        await txn.update(
          'Promotion_Groups',
          updateData,
          where: 'promo_group_id = ?',
          whereArgs: [groupId],
        );
      } else {
        await txn.insert('Promotion_Groups', {
          'promo_group_id': groupId,
          'list_id': listId,
          'promo_group_name': name,
          'display_name': resolvedDisplayName,
          'condition_value': conditionValue ?? '',
          'promo_id': promoId,
        });
      }
    });
  }

  //ลบกลุ่ม
  Future<void> deletePromotionGroup(String groupId) async {
    final db = await database;

    await db.transaction((txn) async {
      final rows = await txn.rawQuery(
        '''
        SELECT i.item_id FROM Items i
        INNER JOIN Item_Promotion_Mapping m ON m.item_id = i.item_id
        WHERE m.promo_group_id = ?
        ''',
        [groupId],
      );
      for (final r in rows) {
        await txn.delete(
          'Items',
          where: 'item_id = ?',
          whereArgs: [r['item_id']],
        );
      }

      final prow = await txn.query(
        'Promotion_Groups',
        columns: ['promo_id'],
        where: 'promo_group_id = ?',
        whereArgs: [groupId],
        limit: 1,
      );
      await txn.delete(
        'Promotion_Groups',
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
        'Promotion_Groups',
        {'promo_group_name': newGroupName},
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
    int? historyId, {
    int? selectedCatalogPromoId,
    String? catalogPromoLabel,
    String? conditionValue,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      int? _itemIdFromDynamic(dynamic rawId) {
        if (rawId is int) return rawId;
        if (rawId is num) return rawId.toInt();
        if (rawId is String) return int.tryParse(rawId);
        return null;
      }

      String subWhere;
      List<dynamic> subArgs;
      if (historyId != null) {
        subWhere = ' AND i.history_id = ?';
        subArgs = [promoGroupId, historyId];
      } else {
        subWhere = ' AND i.title_id = ? AND i.history_id IS NULL';
        subArgs = [promoGroupId, titleId];
      }
      final toRemove = await txn.rawQuery('''
        SELECT i.item_id FROM Items i
        INNER JOIN Item_Promotion_Mapping m ON m.item_id = i.item_id
        WHERE m.promo_group_id = ? $subWhere
        ''', subArgs);

      final existingItemIds = <int>{
        for (final r in toRemove)
          if (r['item_id'] is int) r['item_id'] as int,
      };
      final incomingExistingItemIds = <int>{
        for (final item in items)
          if (_itemIdFromDynamic(item['item_id']) != null)
            _itemIdFromDynamic(item['item_id'])!,
      };

      final itemIdsToUnmap = existingItemIds.difference(
        incomingExistingItemIds,
      );
      for (final itemId in itemIdsToUnmap) {
        await txn.delete(
          'Item_Promotion_Mapping',
          where: 'item_id = ? AND promo_group_id = ?',
          whereArgs: [itemId, promoGroupId],
        );
      }

      for (final item in items) {
        final ins = _stripItemToBaseColumns(item);
        final itemId = _itemIdFromDynamic(item['item_id']);
        int mappedItemId;
        final shouldReuseExistingItem = itemId != null;
        if (shouldReuseExistingItem) {
          await txn.update(
            'Items',
            ins,
            where: 'item_id = ?',
            whereArgs: [itemId],
          );
          mappedItemId = itemId!;
        } else {
          ins['title_id'] = titleId;
          ins['history_id'] = historyId;
          mappedItemId = await txn.insert('Items', ins);
        }

        await txn.insert('Item_Promotion_Mapping', {
          'item_id': mappedItemId,
          'promo_group_id': promoGroupId,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      await txn.update(
        'Promotion_Groups',
        {
          'promo_group_name': promoGroupName,
          if (selectedCatalogPromoId != null)
            'promo_id': selectedCatalogPromoId,
          if (conditionValue != null) 'condition_value': conditionValue,
        },
        where: 'promo_group_id = ?',
        whereArgs: [promoGroupId],
      );
      final prow = await txn.query(
        'Promotion_Groups',
        columns: ['promo_id'],
        where: 'promo_group_id = ?',
        whereArgs: [promoGroupId],
        limit: 1,
      );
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
        'title_id': titleId,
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
    final currentItems = await db.rawQuery(
      '''
      $_sqlItemsHydratedSelect
      WHERE i.title_id = ? AND i.history_id IS NULL
      ''',
      [titleId],
    );

    if (currentItems.isEmpty) {
      return -1;
    }

    late int newHistoryId;
    await db.transaction((txn) async {
      newHistoryId = await txn.insert('History', {
        'title_id': titleId,
        'title': titleText,
        'total_before_discount': totalBefore,
        'total_discount': totalDiscount,
        'net_total': totalBefore - totalDiscount,
        'datetime': DateTime.now().toIso8601String(),
        'is_pending': 0,
      });

      await _copyLiveItemsIntoHistoryTxn(
        txn,
        currentItems,
        titleId,
        newHistoryId,
      );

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
      where: 'title_id = ? AND history_id IS NULL',
      whereArgs: [titleId],
    );

    return newHistoryId;
  }

  Future<void> _copyLiveItemsIntoHistoryTxn(
    Transaction txn,
    List<Map<String, dynamic>> currentItems,
    int titleId,
    int historyId,
  ) async {
    for (final item in currentItems) {
      final gid = item['promo_group_id'] as String?;
      final hasPromo =
          _intFromDb(item['promotion']) == 1 && gid != null && gid.isNotEmpty;
      final ins = _stripItemToBaseColumns(item);
      ins['title_id'] = titleId;
      ins['history_id'] = historyId;
      final nid = await txn.insert('Items', ins);
      if (hasPromo) {
        await txn.insert('Item_Promotion_Mapping', {
          'item_id': nid,
          'promo_group_id': gid,
        });
      }
    }
  }

  /// Mirrors the current live list into a single pending History row (updates on each call).
  Future<void> upsertPendingHistorySnapshot({
    required int titleId,
    required String titleText,
    required double totalBefore,
    required double totalDiscount,
    required List<Discount> discounts,
  }) async {
    final db = await database;
    final currentItems = await db.rawQuery(
      '''
      $_sqlItemsHydratedSelect
      WHERE i.title_id = ? AND i.history_id IS NULL
      ''',
      [titleId],
    );

    await db.transaction((txn) async {
      final pendingRows = await txn.query(
        'History',
        columns: ['history_id'],
        where: 'title_id = ? AND is_pending = 1',
        whereArgs: [titleId],
        limit: 1,
      );

      if (currentItems.isEmpty) {
        if (pendingRows.isNotEmpty) {
          final hid = pendingRows.first['history_id'] as int;
          await txn.delete(
            'History',
            where: 'history_id = ?',
            whereArgs: [hid],
          );
        }
        return;
      }

      final now = DateTime.now().toIso8601String();
      late int historyId;

      if (pendingRows.isEmpty) {
        historyId = await txn.insert('History', {
          'title_id': titleId,
          'title': titleText,
          'total_before_discount': totalBefore,
          'total_discount': totalDiscount,
          'net_total': totalBefore - totalDiscount,
          'datetime': now,
          'is_pending': 1,
        });
      } else {
        historyId = pendingRows.first['history_id'] as int;
        await txn.delete(
          'Items',
          where: 'history_id = ?',
          whereArgs: [historyId],
        );
        await txn.delete(
          'applied_discounts',
          where: 'history_id = ?',
          whereArgs: [historyId],
        );
        await txn.update(
          'History',
          {
            'title': titleText,
            'total_before_discount': totalBefore,
            'total_discount': totalDiscount,
            'net_total': totalBefore - totalDiscount,
            'datetime': now,
          },
          where: 'history_id = ?',
          whereArgs: [historyId],
        );
      }

      await _copyLiveItemsIntoHistoryTxn(
        txn,
        currentItems,
        titleId,
        historyId,
      );

      for (final discount in discounts) {
        await txn.insert('applied_discounts', {
          'history_id': historyId,
          'description': discount.description,
          'amount': discount.amount,
        });
      }
    });
  }

  /// Marks the pending snapshot as finalized and removes live items (same as end of [saveCurrentListToHistory]).
  Future<void> finalizePendingHistory(int titleId) async {
    final db = await database;
    final pending = await db.query(
      'History',
      columns: ['history_id'],
      where: 'title_id = ? AND is_pending = 1',
      whereArgs: [titleId],
      limit: 1,
    );

    if (pending.isEmpty) {
      return;
    }

    await db.update(
      'History',
      {'is_pending': 0},
      where: 'title_id = ? AND is_pending = 1',
      whereArgs: [titleId],
    );

    await db.delete(
      'Items',
      where: 'title_id = ? AND history_id IS NULL',
      whereArgs: [titleId],
    );
  }

  Future<Map<String, dynamic>?> getTitleById(int titleId) async {
    final db = await database;
    final rows = await db.query(
      'Title',
      where: 'title_id = ?',
      whereArgs: [titleId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<Map<String, dynamic>?> getHistoryById(int historyId) async {
    final db = await database;
    final rows = await db.query(
      'History',
      where: 'history_id = ?',
      whereArgs: [historyId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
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
      columns: ['title_id'],
      where: 'title = ?',
      whereArgs: [titleText],
      limit: 1,
    );
    if (result.isNotEmpty) {
      return result.first['title_id'] as int;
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
    final maps = await db.rawQuery(
      '''
      $_sqlItemsHydratedSelect
      WHERE i.name = ? AND i.history_id = ?
      LIMIT 1
      ''',
      [name, historyId],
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
    final maps = await db.rawQuery(
      '''
      $_sqlItemsHydratedSelect
      WHERE i.name = ? AND i.title_id = ? AND i.history_id IS NULL
      LIMIT 1
      ''',
      [name, titleId],
    );

    if (maps.isNotEmpty) {
      return maps.first;
    }
    return null;
  }

  Future<int> countItemsWithSimilarName(String baseName, int titleId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM Items WHERE name LIKE ? AND title_id = ? AND history_id IS NULL',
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
    final newId = await db.insert('Items', {
      'title_id': titleId,
      'barcode': barcode,
      'name': name,
      'price': price,
      'quantity': quantity,
      'history_id': historyId,
      'is_checked_out': 0,
    });
    if (promotion == 1) {
      await db.insert('Item_Promotion_Mapping', {
        'item_id': newId,
        'promo_group_id': promoGroupId,
      });
    }
    return newId;
  }

  Future<void> insertItem(Map<String, dynamic> itemData) async {
    final db = await database;
    final copy = Map<String, dynamic>.from(itemData);
    final promo = _intFromDb(copy.remove('promotion'));
    final gid = copy.remove('promo_group_id') as String?;
    copy.remove('promo_group_name');
    copy.remove('promo_type');
    copy.remove('promo_id');
    copy.remove('condition_value');
    copy.remove('promo_display_name');
    copy.remove('title_Id'); // ชื่อคอลัมน์เก่าเท่านั้น — ห้ามลบ title_id
    final id = await db.insert(
      'Items',
      copy,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (promo == 1 && gid != null && gid.isNotEmpty) {
      await db.insert('Item_Promotion_Mapping', {
        'item_id': id,
        'promo_group_id': gid,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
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
    newItemData['title_id'] = titleId;
    newItemData.remove('item_id');
    newItemData.remove('promotion');
    newItemData.remove('promo_group_id');
    newItemData.remove('promo_group_name');
    newItemData.remove('promo_type');
    newItemData.remove('title_Id');
    newItemData.remove('promo_id');
    newItemData.remove('condition_value');
    newItemData.remove('promo_display_name');

    final id = await db.insert(
      'Items',
      newItemData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    final promo = _intFromDb(itemData['promotion']);
    final gid = itemData['promo_group_id'] as String?;
    if (promo == 1 && gid != null && gid.isNotEmpty) {
      await db.insert('Item_Promotion_Mapping', {
        'item_id': id,
        'promo_group_id': gid,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<int> saveItem({
    required String titleText,
    required Map<String, dynamic> itemData,
  }) async {
    final db = await database;
    final titleId = await getOrCreateTitleId(titleText, txn: db);
    final barcode = itemData['barcode'];
    final existingItems = await db.rawQuery(
      '''
      SELECT i.item_id, i.quantity
      FROM Items i
      WHERE i.title_id = ? AND i.barcode = ? AND i.history_id IS NULL
      LIMIT 1
      ''',
      [titleId, barcode],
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
      final copy = Map<String, dynamic>.from(itemData);
      copy['title_id'] = titleId;
      copy.remove('title_Id');
      final promo = _intFromDb(copy.remove('promotion'));
      final gid = copy.remove('promo_group_id') as String?;
      copy.remove('promo_group_name');
      copy.remove('promo_type');
      final id = await db.insert('Items', copy);
      if (promo == 1 && gid != null && gid.isNotEmpty) {
        await db.insert('Item_Promotion_Mapping', {
          'item_id': id,
          'promo_group_id': gid,
        });
      }
      return id;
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

  // คัดลอกไปวางทับของเดิมใน db.dart

  Future<List<Map<String, dynamic>>> getItemsByPromoGroup(
    String promoGroupId, {
    int? listId, // <-- เพิ่ม
    int? historyId, // <-- เพิ่ม
    int? excludeItemId,
  }) async {
    final db = await database;
    var where = 'm.promo_group_id = ?';
    final args = <dynamic>[promoGroupId];
    if (historyId != null) {
      where += ' AND i.history_id = ?';
      args.add(historyId);
    } else if (listId != null) {
      where += ' AND i.title_id = ? AND i.history_id IS NULL';
      args.add(listId);
    }
    if (excludeItemId != null) {
      where += ' AND i.item_id != ?';
      args.add(excludeItemId);
    }
    return db.rawQuery('''
      $_sqlItemsHydratedSelect
      WHERE $where
      ''', args);
  }

  Future<int> deleteItemsByPromoGroup(String promoGroupId) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT item_id FROM Item_Promotion_Mapping WHERE promo_group_id = ?',
      [promoGroupId],
    );
    for (final r in rows) {
      await db.delete('Items', where: 'item_id = ?', whereArgs: [r['item_id']]);
    }
    return rows.length;
  }

  Future<List<Map<String, dynamic>>> getAllDataByTitle(String titleText) async {
    final db = await database;
    return await db.rawQuery(
      '''
      $_sqlItemsHydratedSelectWithTitle
      WHERE t.title = ? AND i.history_id IS NULL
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
      $_sqlItemsHydratedSelectWithTitle
      WHERE t.title = ? AND i.barcode = ? AND i.history_id IS NULL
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
    final results = await db.rawQuery(
      '''
      $_sqlItemsHydratedSelect
      WHERE i.title_id = ? AND i.barcode = ? AND i.history_id IS NULL
      LIMIT 1
      ''',
      [titleId, barcode],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<List<Map<String, dynamic>>> getAllDataByTitleId(int titleId) async {
    final db = await database;
    return await db.rawQuery(
      '''
      $_sqlItemsHydratedSelectWithTitle
      WHERE i.title_id = ? AND i.history_id IS NULL
      ''',
      [titleId],
    );
  }

  Future<List<Map<String, dynamic>>> getAllHistoryRecords() async {
    final db = await database;
    return await db.query(
      'History',
      orderBy: 'is_pending DESC, datetime DESC',
    );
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
    return db.rawQuery(
      '''
      $_sqlItemsHydratedSelect
      WHERE i.history_id = ?
      ''',
      [historyId],
    );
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
      String whereClause = 'promo_group_name = ? AND list_id = ?';
      final whereArgs = <dynamic>[name, listId];

      if (currentGroupIdToExclude != null) {
        whereClause += ' AND promo_group_id != ?';
        whereArgs.add(currentGroupIdToExclude);
      }

      final result = await db.query(
        'Promotion_Groups',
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
      var sql = '''
SELECT 1 FROM Items i
INNER JOIN Item_Promotion_Mapping m ON m.item_id = i.item_id
INNER JOIN Promotion_Groups g ON g.promo_group_id = m.promo_group_id
WHERE i.history_id = ? AND g.promo_group_name = ?
''';
      final whereArgs = <dynamic>[historyId, name];
      if (currentGroupIdToExclude != null) {
        sql += ' AND g.promo_group_id != ?';
        whereArgs.add(currentGroupIdToExclude);
      }
      sql += ' LIMIT 1';
      final result = await db.rawQuery(sql, whereArgs);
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
    await updatePromoGroupDetails(promoGroupId, newGroupName, newPromoType);
  }

  Future<void> updatePromoGroupInfoInHistory(
    String promoGroupId,
    String newGroupName,
    String newPromoType,
    int historyId,
  ) async {
    await updatePromoGroupDetails(promoGroupId, newGroupName, newPromoType);
  }

  //ฟังก์ชันสำหรับเช็กชื่อกลุ่มโปรโมชันซ้ำ (เฉพาะใน List เดียวกัน)
  Future<bool> checkPromoGroupNameExists(
    String groupName,
    int listId,
    String currentGroupId,
  ) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Promotion_Groups',
      where: 'promo_group_name = ? AND list_id = ? AND promo_group_id != ?',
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
    var sql = '''
SELECT 1 FROM Items i
LEFT JOIN Item_Promotion_Mapping m ON m.item_id = i.item_id
WHERE i.name = ? AND i.title_id = ? AND i.history_id IS NULL AND m.item_id IS NULL
''';
    final args = <dynamic>[name, titleId];
    if (excludeItemId != null) {
      sql += ' AND i.item_id != ?';
      args.add(excludeItemId);
    }
    sql += ' LIMIT 1';
    final maps = await db.rawQuery(sql, args);
    return maps.isNotEmpty;
  }

  //ตรวจสอบชื่อซ้ำใน title_id
  Future<bool> itemExistsWithNameInTitle(
    String name,
    int titleId, {
    int? excludeItemId,
    String? excludeGroupId,
  }) async {
    final db = await database;
    var sql = '''
SELECT 1 FROM Items i
WHERE i.name = ? AND i.title_id = ? AND i.history_id IS NULL
''';
    final args = <dynamic>[name, titleId];
    if (excludeItemId != null) {
      sql += ' AND i.item_id != ?';
      args.add(excludeItemId);
    }
    if (excludeGroupId != null) {
      sql +=
          ' AND NOT EXISTS (SELECT 1 FROM Item_Promotion_Mapping m WHERE m.item_id = i.item_id AND m.promo_group_id = ?)';
      args.add(excludeGroupId);
    }
    sql += ' LIMIT 1';
    final maps = await db.rawQuery(sql, args);
    return maps.isNotEmpty;
  }

  Future<bool> itemExistsWithNameInHistory(
    String name,
    int historyId, {
    int? excludeItemId,
    String? excludeGroupId,
  }) async {
    final db = await database;
    var sql = '''
SELECT 1 FROM Items i
WHERE i.name = ? AND i.history_id = ?
''';
    final args = <dynamic>[name, historyId];
    if (excludeItemId != null) {
      sql += ' AND i.item_id != ?';
      args.add(excludeItemId);
    }
    if (excludeGroupId != null) {
      sql +=
          ' AND NOT EXISTS (SELECT 1 FROM Item_Promotion_Mapping m WHERE m.item_id = i.item_id AND m.promo_group_id = ?)';
      args.add(excludeGroupId);
    }
    sql += ' LIMIT 1';
    final maps = await db.rawQuery(sql, args);
    return maps.isNotEmpty;
  }

  Future<List<String>> getAllItemNamesInTitle(int titleId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Items',
      columns: ['name'],
      where: 'title_id = ?',
      whereArgs: [titleId],
    );
    return List<String>.from(maps.map((map) => map['name'] as String));
  }

  Future<List<String>> getAllItemNamesInHistory(int historyId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Items',
      columns: ['name'],
      where: 'history_id = ?',
      whereArgs: [historyId],
    );
    return List<String>.from(maps.map((map) => map['name'] as String));
  }

  Future<bool> historyTitleExists(String title) async {
    final db = await database;
    final result = await db.rawQuery(
      '''
      SELECT 1 FROM History
      WHERE title = ? AND COALESCE(is_pending, 0) = 0
      LIMIT 1
      ''',
      [title],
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
    final results = await db.rawQuery(
      '''
      SELECT title FROM History
      WHERE title LIKE ? AND COALESCE(is_pending, 0) = 0
      ''',
      ['$baseTitle%'],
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
      'SELECT COUNT(*) FROM Items WHERE barcode = ? AND title_id = ? AND history_id IS NULL',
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
    await db.delete('Title', where: 'title_id = ?', whereArgs: [titleId]);
  }

  Future<Map<String, dynamic>?> getItemByBarcodeAndHistoryId(
    String barcode,
    int historyId,
  ) async {
    final db = await database;
    final results = await db.rawQuery(
      '''
      $_sqlItemsHydratedSelect
      WHERE i.history_id = ? AND i.barcode = ?
      LIMIT 1
      ''',
      [historyId, barcode],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<Map<String, dynamic>?> getLatestItemTemplateByBarcode(
    String barcode,
  ) async {
    final db = await database;
    final results = await db.rawQuery(
      '''
      SELECT name, price
      FROM Items
      WHERE barcode = ?
      ORDER BY item_id DESC
      LIMIT 1
      ''',
      [barcode],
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
