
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
      version: 2,
      onCreate: (db, version) async {
        await _createSalesTables(db);
        await _createMenuTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createMenuTable(db);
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

  Future<void> _createMenuTable(DatabaseExecutor db) async {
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

  // MENU MANAGEMENT

  Future<int> addMenuItem({
    required String itemName,
    required double sellingPrice,
  }) async {
    final db = await database;

    return db.insert('menu_items', {
      'item_name': itemName,
      'selling_price': sellingPrice,
      'is_active': 1,
    });
  }

  Future<List<Map<String, dynamic>>> getMenuItems({
    bool activeOnly = true,
  }) async {
    final db = await database;

    return db.query(
      'menu_items',
      where: activeOnly ? 'is_active = ?' : null,
      whereArgs: activeOnly ? [1] : null,
      orderBy: 'item_name COLLATE NOCASE ASC',
    );
  }

  Future<void> updateMenuItem({
    required int itemId,
    required String itemName,
    required double sellingPrice,
  }) async {
    final db = await database;

    await db.update(
      'menu_items',
      {
        'item_name': itemName,
        'selling_price': sellingPrice,
      },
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
