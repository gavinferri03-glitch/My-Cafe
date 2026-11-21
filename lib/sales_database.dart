
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class SalesDatabase {
  SalesDatabase._();

  static final SalesDatabase instance = SalesDatabase._();
  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;

    final dbPath = path.join(
      await getDatabasesPath(),
      'yasodhara_cafe.db',
    );

    _db = await openDatabase(
      dbPath,
      version: 3,
      onCreate: (db, version) async {
        await _createSalesTables(db);
        await _createCategoryTable(db);

        final categoryId = await db.insert(
          'menu_categories',
          {'category_name': 'Uncategorized'},
        );

        await _createMenuTable(db, categoryId);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createMenuTableLegacy(db);
        }

        if (oldVersion < 3) {
          await _createCategoryTable(db);

          final categoryId = await db.insert(
            'menu_categories',
            {'category_name': 'Uncategorized'},
          );

          await db.execute('''
            ALTER TABLE menu_items
            ADD COLUMN category_id INTEGER NOT NULL
            DEFAULT $categoryId
          ''');
        }
      },
    );

    return _db!;
  }

  Future<void> _createSalesTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE sales_bills (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bill_number TEXT NOT NULL UNIQUE,
        customer_name TEXT NOT NULL,
        total REAL NOT NULL,
        payment_status TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sales_bill_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bill_id INTEGER NOT NULL,
        item_name TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit_price REAL NOT NULL,
        line_total REAL NOT NULL,
        FOREIGN KEY (bill_id)
          REFERENCES sales_bills (id)
          ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createCategoryTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE menu_categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_name TEXT NOT NULL COLLATE NOCASE UNIQUE
      )
    ''');
  }

  Future<void> _createMenuTable(
    DatabaseExecutor db,
    int categoryId,
  ) async {
    await db.execute('''
      CREATE TABLE menu_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_name TEXT NOT NULL,
        selling_price REAL NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        category_id INTEGER NOT NULL DEFAULT $categoryId,
        FOREIGN KEY (category_id)
          REFERENCES menu_categories (id)
      )
    ''');
  }

  Future<void> _createMenuTableLegacy(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE menu_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_name TEXT NOT NULL,
        selling_price REAL NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  double _calculateTotal(List<Map<String, dynamic>> items) {
    return items.fold<double>(
      0,
      (sum, item) =>
          sum +
          (item['quantity'] as num).toDouble() *
              (item['unitPrice'] as num).toDouble(),
    );
  }

  // CATEGORY MANAGEMENT

  Future<int> addCategory(String categoryName) async {
    final db = await database;

    final name = categoryName.trim();

    if (name.isEmpty) {
      throw ArgumentError('Category name cannot be empty.');
    }

    return db.insert(
      'menu_categories',
      {'category_name': name},
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final db = await database;

    return db.query(
      'menu_categories',
      orderBy: 'category_name COLLATE NOCASE ASC',
    );
  }

  Future<void> updateCategory({
    required int categoryId,
    required String categoryName,
  }) async {
    final db = await database;

    final name = categoryName.trim();

    if (name.isEmpty) {
      throw ArgumentError('Category name cannot be empty.');
    }

    await db.update(
      'menu_categories',
      {'category_name': name},
      where: 'id = ?',
      whereArgs: [categoryId],
    );
  }

  Future<void> deleteCategory(int categoryId) async {
    final db = await database;

    final uncategorized = await db.query(
      'menu_categories',
      where: 'category_name = ?',
      whereArgs: ['Uncategorized'],
      limit: 1,
    );

    int defaultId;

    if (uncategorized.isNotEmpty) {
      defaultId = uncategorized.first['id'] as int;
    } else {
      defaultId = await db.insert(
        'menu_categories',
        {'category_name': 'Uncategorized'},
      );
    }

    if (defaultId == categoryId) {
      throw StateError('The Uncategorized category cannot be deleted.');
    }

    await db.transaction((txn) async {
      await txn.update(
        'menu_items',
        {'category_id': defaultId},
        where: 'category_id = ?',
        whereArgs: [categoryId],
      );

      await txn.delete(
        'menu_categories',
        where: 'id = ?',
        whereArgs: [categoryId],
      );
    });
  }

  // MENU MANAGEMENT

  Future<int> addMenuItem({
    required String itemName,
    required double sellingPrice,
    int? categoryId,
  }) async {
    final db = await database;

    final categories = categoryId == null
        ? await getCategories()
        : await db.query(
            'menu_categories',
            where: 'id = ?',
            whereArgs: [categoryId],
            limit: 1,
          );

    if (categories.isEmpty) {
      throw StateError('Please select a valid category.');
    }

    final selectedCategoryId =
        categoryId ?? categories.first['id'] as int;

    return db.insert('menu_items', {
      'item_name': itemName.trim(),
      'selling_price': sellingPrice,
      'is_active': 1,
      'category_id': selectedCategoryId,
    });
  }

  Future<List<Map<String, dynamic>>> getMenuItems({
    bool activeOnly = true,
    int? categoryId,
  }) async {
    final db = await database;

    final conditions = <String>[];
    final arguments = <Object?>[];

    if (activeOnly) {
      conditions.add('m.is_active = ?');
      arguments.add(1);
    }

    if (categoryId != null) {
      conditions.add('m.category_id = ?');
      arguments.add(categoryId);
    }

    return db.rawQuery('''
      SELECT
        m.*,
        c.category_name
      FROM menu_items m
      LEFT JOIN menu_categories c
        ON c.id = m.category_id
      ${conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}'}
      ORDER BY m.item_name COLLATE NOCASE ASC
    ''', arguments);
  }

  Future<void> updateMenuItem({
    required int itemId,
    required String itemName,
    required double sellingPrice,
    int? categoryId,
  }) async {
    final db = await database;

    final values = <String, Object?>{
      'item_name': itemName.trim(),
      'selling_price': sellingPrice,
    };

    if (categoryId != null) {
      values['category_id'] = categoryId;
    }

    await db.update(
      'menu_items',
      values,
      where: 'id = ?',
      whereArgs: [itemId],
    );
  }

  Future<void> setMenuItemActive({
    required int itemId,
    required bool active,
  }) async {
    final db = await database;

    await db.update(
      'menu_items',
      {'is_active': active ? 1 : 0},
      where: 'id = ?',
      whereArgs: [itemId],
    );
  }

  // SALES MANAGEMENT

  Future<int> createBill({
    required String customerName,
    required List<Map<String, dynamic>> items,
  }) async {
    final db = await database;
    final total = _calculateTotal(items);

    return db.transaction((txn) async {
      final id = await txn.insert('sales_bills', {
        'bill_number': 'TEMP',
        'customer_name': customerName,
        'total': total,
        'payment_status': null,
        'created_at': DateTime.now().toIso8601String(),
      });

      final billNumber = 'YSC-${id.toString().padLeft(5, '0')}';

      await txn.update(
        'sales_bills',
        {'bill_number': billNumber},
        where: 'id = ?',
        whereArgs: [id],
      );

      for (final item in items) {
        final quantity = (item['quantity'] as num).toDouble();
        final price = (item['unitPrice'] as num).toDouble();

        await txn.insert('sales_bill_items', {
          'bill_id': id,
          'item_name': item['itemName'],
          'quantity': quantity,
          'unit_price': price,
          'line_total': quantity * price,
        });
      }

      return id;
    });
  }

  Future<List<Map<String, dynamic>>> getAllBills() async {
    final db = await database;

    final bills = await db.query(
      'sales_bills',
      orderBy: 'id DESC',
    );

    final result = <Map<String, dynamic>>[];

    for (final bill in bills) {
      final items = await db.query(
        'sales_bill_items',
        where: 'bill_id = ?',
        whereArgs: [bill['id']],
      );

      result.add({
        ...bill,
        'items': items,
      });
    }

    return result;
  }

  Future<void> updatePendingBill({
    required int billId,
    required String customerName,
    required List<Map<String, dynamic>> items,
  }) async {
    final db = await database;
    final total = _calculateTotal(items);

    await db.transaction((txn) async {
      final bills = await txn.query(
        'sales_bills',
        columns: ['payment_status'],
        where: 'id = ?',
        whereArgs: [billId],
      );

      if (bills.isEmpty || bills.first['payment_status'] != null) {
        throw StateError('This bill is locked and cannot be edited.');
      }

      await txn.update(
        'sales_bills',
        {
          'customer_name': customerName,
          'total': total,
        },
        where: 'id = ? AND payment_status IS NULL',
        whereArgs: [billId],
      );

      await txn.delete(
        'sales_bill_items',
        where: 'bill_id = ?',
        whereArgs: [billId],
      );

      for (final item in items) {
        final quantity = (item['quantity'] as num).toDouble();
        final price = (item['unitPrice'] as num).toDouble();

        await txn.insert('sales_bill_items', {
          'bill_id': billId,
          'item_name': item['itemName'],
          'quantity': quantity,
          'unit_price': price,
          'line_total': quantity * price,
        });
      }
    });
  }

  Future<void> finalizeBill({
    required int billId,
    required String status,
  }) async {
    if (status != 'PAID' && status != 'CREDIT') {
      throw ArgumentError('Status must be PAID or CREDIT.');
    }

    final db = await database;

    final updated = await db.update(
      'sales_bills',
      {'payment_status': status},
      where: 'id = ? AND payment_status IS NULL',
      whereArgs: [billId],
    );

    if (updated == 0) {
      throw StateError(
        'This bill is already locked or does not exist.',
      );
    }
  }
}
