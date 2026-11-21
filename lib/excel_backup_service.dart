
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
          final value = record[field];
          return TextCellValue(value?.toString() ?? '');
        }).toList(),
      );
    }
  }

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
      ['item_name', 'selling_price', 'is_active', 'category_name'],
    );

    _writeRows(
      excel['Sales Bills'],
      ['Bill Number', 'Customer Name', 'Total', 'Payment Status', 'Created At'],
      bills,
      ['bill_number', 'customer_name', 'total', 'payment_status', 'created_at'],
    );

    _writeRows(
      excel['Sales Details'],
      ['Bill Number', 'Item Name', 'Quantity', 'Unit Price', 'Line Total'],
      saleDetails,
      ['bill_number', 'item_name', 'quantity', 'unit_price', 'line_total'],
    );

    _writeRows(
      excel['Expenses'],
      ['Title', 'Category', 'Amount', 'Expense Date', 'Note', 'Created At'],
      expenses,
      ['title', 'category', 'amount', 'expense_date', 'note', 'created_at'],
    );

    final bytes = excel.encode();

    if (bytes == null) {
      throw Exception('Could not create the Excel backup.');
    }

    return Uint8List.fromList(bytes);
  }

