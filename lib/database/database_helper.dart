
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('vyapar_diary.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        phone TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        note TEXT,
        date TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE opening_balances (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        balance_type TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts (id)
      )
    ''');
  }

  // Insert account
  Future<int> insertAccount({
    required String name,
    required String type,
    String? phone,
  }) async {
    final db = await database;

    return await db.insert('accounts', {
      'name': name,
      'type': type,
      'phone': phone,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // Get all accounts
  Future<List<Map<String, dynamic>>> getAccounts() async {
    final db = await database;

    return await db.query(
      'accounts',
      orderBy: 'id DESC',
    );
  }

  // Get one account by ID
  Future<Map<String, dynamic>?> getAccountById(int id) async {
    final db = await database;

    final result = await db.query(
      'accounts',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return result.first;
  }

  // Get transactions of an account
  Future<List<Map<String, dynamic>>> getAccountTransactions(
    int accountId,
  ) async {
    final db = await database;

    return await db.query(
      'transactions',
      where: 'account_id = ?',
      whereArgs: [accountId],
      orderBy: 'date DESC, id DESC',
    );
  }

  // Add a transaction
  Future<int> insertTransaction({
    required int accountId,
    required String type,
    required double amount,
    String? note,
  }) async {
    final db = await database;

    return await db.insert('transactions', {
      'account_id': accountId,
      'type': type,
      'amount': amount,
      'note': note,
      'date': DateTime.now().toIso8601String(),
    });
  }
}
