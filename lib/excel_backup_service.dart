
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:sqflite/sqflite.dart';

import 'sales_database.dart';

class ExcelImportSummary {
  final int categoriesAdded;
  final int menuItemsAdded;
  final int billsAdded;
  final int saleItemsAdded;
  final int expensesAdded;
  final int duplicatesSkipped;

  const ExcelImportSummary({
    required this.categoriesAdded,
    required this.menuItemsAdded,
    required this.billsAdded,
    required this.saleItemsAdded,
    required this.expensesAdded,
    required this.duplicatesSkipped,
  });

  int get totalAdded =>
      categoriesAdded +
      menuItemsAdded +
      billsAdded +
      saleItemsAdded +
      expensesAdded;
}

class ExcelBackupService {
  ExcelBackupService._();

  static final ExcelBackupService instance =
      ExcelBackupService._();

  Future<Database> _database() async {
    final db = await SalesDatabase.instance.database;

    await db.execute('''
      CREATE TABLE IF NOT EXISTS expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        expense_date TEXT NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    return db;
  }

  String _value(List<Data?> row, int index) {
    if (index >= row.length) return '';
    return row[index]?.value?.toString().trim() ?? '';
  }

  double? _number(String value) {
    return double.tryParse(value.trim());
  }

  void _writeRows(
    Sheet sheet,
    List<String> headers,
    List<Map<String, Object?>> records,
    List<String> fields,
  ) {
    sheet.appendRow(
      headers.map((value) => TextCellValue(value)).toList(),
    );

    for (final record in records) {
      sheet.appendRow(
        fields.map((field) {
          return TextCellValue(
            record[field]?.toString() ?? '',
          );
        }).toList(),
      );
    }
  }

  // CREATE EXCEL BACKUP

  Future<Uint8List> createBackup() async {
    final db = await _database();

    final categories = await db.query(
      'menu_categories',
      orderBy: 'category_name COLLATE NOCASE',
    );

    final menuItems = await db.rawQuery('''
      SELECT
        menu_items.item_name,
        menu_items.selling_price,
        menu_items.is_active,
        menu_categories.category_name
      FROM menu_items
      LEFT JOIN menu_categories
        ON menu_items.category_id = menu_categories.id
      ORDER BY menu_items.item_name COLLATE NOCASE
    ''');

    final bills = await db.query(
      'sales_bills',
      orderBy: 'created_at',
    );

    final saleDetails = await db.rawQuery('''
      SELECT
        sales_bills.bill_number,
        sales_bill_items.item_name,
        sales_bill_items.quantity,
        sales_bill_items.unit_price,
        sales_bill_items.line_total
      FROM sales_bill_items
      INNER JOIN sales_bills
        ON sales_bill_items.bill_id = sales_bills.id
      ORDER BY sales_bill_items.id
    ''');

    final expenses = await db.query(
      'expenses',
      orderBy: 'expense_date',
    );

    final excel = Excel.createExcel();
    excel.rename('Sheet1', 'Categories');

    _writeRows(
      excel['Categories'],
      ['Category Name'],
      categories,
      ['category_name'],
    );

    _writeRows(
      excel['Menu Items'],
      ['Item Name', 'Selling Price', 'Active', 'Category'],
      menuItems,
      [
        'item_name',
        'selling_price',
        'is_active',
        'category_name',
      ],
    );

    _writeRows(
      excel['Sales Bills'],
      [
        'Bill Number',
        'Customer Name',
        'Total',
        'Payment Status',
        'Created At',
      ],
      bills,
      [
        'bill_number',
        'customer_name',
        'total',
        'payment_status',
        'created_at',
      ],
    );

    _writeRows(
      excel['Sales Details'],
      [
        'Bill Number',
        'Item Name',
        'Quantity',
        'Unit Price',
        'Line Total',
      ],
      saleDetails,
      [
        'bill_number',
        'item_name',
        'quantity',
        'unit_price',
        'line_total',
      ],
    );

    _writeRows(
      excel['Expenses'],
      [
        'Title',
        'Category',
        'Amount',
        'Expense Date',
        'Note',
        'Created At',
      ],
      expenses,
      [
        'title',
        'category',
        'amount',
        'expense_date',
        'note',
        'created_at',
      ],
    );

    final bytes = excel.encode();

    if (bytes == null) {
      throw Exception('Could not create the Excel backup.');
    }

    return Uint8List.fromList(bytes);
  }

  // IMPORT AND MERGE EXCEL BACKUP

  Future<ExcelImportSummary> importBackup(
    Uint8List bytes,
  ) async {
    final excel = Excel.decodeBytes(bytes);
    final db = await _database();

    const requiredSheets = [
      'Categories',
      'Menu Items',
      'Sales Bills',
      'Sales Details',
      'Expenses',
    ];

    for (final name in requiredSheets) {
      if (!excel.tables.containsKey(name)) {
        throw Exception('Missing Excel sheet: $name');
      }
    }

    int categoriesAdded = 0;
    int menuItemsAdded = 0;
    int billsAdded = 0;
    int saleItemsAdded = 0;
    int expensesAdded = 0;
    int duplicatesSkipped = 0;

    await db.transaction((txn) async {
      // CATEGORIES

      final categoryRows =
          excel.tables['Categories']!.rows;

      for (final row in categoryRows.skip(1)) {
        final name = _value(row, 0);

        if (name.isEmpty) continue;

        final existing = await txn.query(
          'menu_categories',
          where: 'LOWER(category_name) = LOWER(?)',
          whereArgs: [name],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          duplicatesSkipped++;
          continue;
        }

        await txn.insert('menu_categories', {
          'category_name': name,
        });

        categoriesAdded++;
      }

      // LOAD EXISTING CATEGORY IDS

      final categoryRecords =
          await txn.query('menu_categories');

      final categoryIds = <String, int>{};

      for (final category in categoryRecords) {
        categoryIds[
          category['category_name'].toString().toLowerCase()
        ] = category['id'] as int;
      }

      // MENU ITEMS

      final menuRows =
          excel.tables['Menu Items']!.rows;

      for (final row in menuRows.skip(1)) {
        final name = _value(row, 0);
        final price = _number(_value(row, 1));
        final activeValue = _value(row, 2);
        final categoryName = _value(row, 3);

        if (name.isEmpty || price == null) continue;

        // Blank categories are assigned to Uncategorized.

        final normalizedCategory =
            categoryName.isEmpty
                ? 'Uncategorized'
                : categoryName;

        final key = normalizedCategory.toLowerCase();

        int? categoryId = categoryIds[key];

        if (categoryId == null) {
          categoryId = await txn.insert(
            'menu_categories',
            {
              'category_name': normalizedCategory,
            },
          );

          categoryIds[key] = categoryId;
          categoriesAdded++;
        }

        final existing = await txn.query(
          'menu_items',
          where: '''
            LOWER(item_name) = LOWER(?)
            AND category_id = ?
            AND selling_price = ?
          ''',
          whereArgs: [
            name,
            categoryId,
            price,
          ],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          duplicatesSkipped++;
          continue;
        }

        await txn.insert('menu_items', {
          'item_name': name,
          'selling_price': price,
          'is_active': activeValue == '0' ? 0 : 1,
          'category_id': categoryId,
        });

        menuItemsAdded++;
      }

      // SALES BILLS

      final billRows =
          excel.tables['Sales Bills']!.rows;

      final billIds = <String, int>{};

      for (final row in billRows.skip(1)) {
        final billNumber = _value(row, 0);

        if (billNumber.isEmpty) continue;

        final existing = await txn.query(
          'sales_bills',
          where: 'bill_number = ?',
          whereArgs: [billNumber],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          billIds[billNumber] =
              existing.first['id'] as int;

          duplicatesSkipped++;
          continue;
        }

        final total = _number(_value(row, 2));

        if (total == null) continue;

        final status = _value(row, 3);
        final createdAt = _value(row, 4);

        final id = await txn.insert(
          'sales_bills',
          {
            'bill_number': billNumber,
            'customer_name': _value(row, 1),
            'total': total,
            'payment_status':
                status.isEmpty ? null : status,
            'created_at': createdAt.isEmpty
                ? DateTime.now().toIso8601String()
                : createdAt,
          },
        );

        billIds[billNumber] = id;
        billsAdded++;
      }

      // SALES DETAILS

      final detailRows =
          excel.tables['Sales Details']!.rows;

      final checkedBillIds = <int>{};
      final billsWithDetails = <int>{};

      for (final row in detailRows.skip(1)) {
        final billNumber = _value(row, 0);
        final itemName = _value(row, 1);
        final quantity = _number(_value(row, 2));
        final unitPrice = _number(_value(row, 3));
        final lineTotal = _number(_value(row, 4));

        final billId = billIds[billNumber];

        if (billId == null ||
            itemName.isEmpty ||
            quantity == null ||
            unitPrice == null ||
            lineTotal == null) {
          continue;
        }

        if (checkedBillIds.add(billId)) {
          final existingDetails = await txn.query(
            'sales_bill_items',
            where: 'bill_id = ?',
            whereArgs: [billId],
            limit: 1,
          );

          if (existingDetails.isNotEmpty) {
            billsWithDetails.add(billId);
          }
        }

        if (billsWithDetails.contains(billId)) {
          duplicatesSkipped++;
          continue;
        }

        await txn.insert(
          'sales_bill_items',
          {
            'bill_id': billId,
            'item_name': itemName,
            'quantity': quantity,
            'unit_price': unitPrice,
            'line_total': lineTotal,
          },
        );

        saleItemsAdded++;
      }

      // EXPENSES

      final expenseRows =
          excel.tables['Expenses']!.rows;

      for (final row in expenseRows.skip(1)) {
        final title = _value(row, 0);
        final category = _value(row, 1);
        final amount = _number(_value(row, 2));
        final expenseDate = _value(row, 3);
        final note = _value(row, 4);
        final createdAt = _value(row, 5);

        if (title.isEmpty ||
            category.isEmpty ||
            amount == null ||
            expenseDate.isEmpty) {
          continue;
        }

        final savedCreatedAt = createdAt.isEmpty
            ? DateTime.now().toIso8601String()
            : createdAt;

        final existing = await txn.query(
          'expenses',
          where: '''
            title = ?
            AND category = ?
            AND amount = ?
            AND expense_date = ?
            AND note IS ?
            AND created_at = ?
          ''',
          whereArgs: [
            title,
            category,
            amount,
            expenseDate,
            note.isEmpty ? null : note,
            savedCreatedAt,
          ],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          duplicatesSkipped++;
          continue;
        }

        await txn.insert(
          'expenses',
          {
            'title': title,
            'category': category,
            'amount': amount,
            'expense_date': expenseDate,
            'note': note.isEmpty ? null : note,
            'created_at': savedCreatedAt,
          },
        );

        expensesAdded++;
      }
    });

    return ExcelImportSummary(
      categoriesAdded: categoriesAdded,
      menuItemsAdded: menuItemsAdded,
      billsAdded: billsAdded,
      saleItemsAdded: saleItemsAdded,
      expensesAdded: expensesAdded,
      duplicatesSkipped: duplicatesSkipped,
    );
  }
}
