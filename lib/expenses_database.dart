import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class ExpenseDatabase {
  ExpenseDatabase._();

  static final ExpenseDatabase instance = ExpenseDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;

    final dbPath = path.join(
      await getDatabasesPath(),
      'yasodhara_cafe.db',
    );

    _db = await openDatabase(
      dbPath,
      version: 3,
      onOpen: (db) async {
        await createExpenseTable(db);
      },
    );

    await createExpenseTable(_db!);
    return _db!;
  }

  Future<void> createExpenseTable(DatabaseExecutor db) async {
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
  }

  Future<int> addExpense({
    required String title,
    required String category,
    required double amount,
    required String expenseDate,
    String note = '',
  }) async {
    final db = await database;

    return db.insert('expenses', {
      'title': title.trim(),
      'category': category,
      'amount': amount,
      'expense_date': expenseDate,
      'note': note.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getExpenses() async {
    final db = await database;

    return db.query(
      'expenses',
      orderBy: 'expense_date DESC, id DESC',
    );
  }

  Future<void> updateExpense({
    required int id,
    required String title,
    required String category,
    required double amount,
    required String expenseDate,
    String note = '',
  }) async {
    final db = await database;

    await db.update(
      'expenses',
      {
        'title': title.trim(),
        'category': category,
        'amount': amount,
        'expense_date': expenseDate,
        'note': note.trim(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteExpense(int id) async {
    final db = await database;

    await db.delete(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}