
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
}
