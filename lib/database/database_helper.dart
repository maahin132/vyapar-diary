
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

    return openDatabase(
      path,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        // Version 1 already contains all required tables.
        // Version 2 adds balance calculation logic in Dart.
        // Existing records remain untouched.
      },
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

    return db.insert('accounts', {
      'name': name,
      'type': type,
      'phone': phone,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // Get all accounts
  Future<List<Map<String, dynamic>>> getAccounts() async {
    final db = await database;

    return db.query(
      'accounts',
      orderBy: 'id DESC',
    );
  }

  // Get one account
  Future<Map<String, dynamic>?> getAccountById(int id) async {
    final db = await database;

    final result = await db.query(
      'accounts',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    return result.isEmpty ? null : result.first;
  }

  // Get account transactions
  Future<List<Map<String, dynamic>>> getAccountTransactions(
    int accountId,
  ) async {
    final db = await database;

    return db.query(
      'transactions',
      where: 'account_id = ?',
      whereArgs: [accountId],
      orderBy: 'date DESC, id DESC',
    );
  }

  // Insert transaction
  Future<int> insertTransaction({
    required int accountId,
    required String type,
    required double amount,
    String? note,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Amount must be greater than zero');
    }

    final db = await database;

    return db.insert('transactions', {
      'account_id': accountId,
      'type': type,
      'amount': amount,
      'note': note,
      'date': DateTime.now().toIso8601String(),
    });
  }

  // Get opening balance
  Future<Map<String, dynamic>?> getOpeningBalance(
    int accountId,
  ) async {
    final db = await database;

    final result = await db.query(
      'opening_balances',
      where: 'account_id = ?',
      whereArgs: [accountId],
      limit: 1,
    );

    return result.isEmpty ? null : result.first;
  }

  // Add or update opening balance
  // balanceType: receivable or payable
  Future<void> saveOpeningBalance({
    required int accountId,
    required double amount,
    required String balanceType,
  }) async {
    if (amount < 0) {
      throw ArgumentError('Opening balance cannot be negative');
    }

    if (!['receivable', 'payable'].contains(balanceType)) {
      throw ArgumentError('Invalid balance type');
    }

    final db = await database;

    await db.transaction((txn) async {
      final existing = await txn.query(
        'opening_balances',
        where: 'account_id = ?',
        whereArgs: [accountId],
        limit: 1,
      );

      if (existing.isEmpty) {
        await txn.insert('opening_balances', {
          'account_id': accountId,
          'amount': amount,
          'balance_type': balanceType,
        });
      } else {
        await txn.update(
          'opening_balances',
          {
            'amount': amount,
            'balance_type': balanceType,
          },
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
      }
    });
  }

  // Calculate balance for one account
  Future<Map<String, double>> getAccountBalance(
    int accountId,
  ) async {
    final account = await getAccountById(accountId);

    if (account == null) {
      throw ArgumentError('Account not found');
    }

    final type = account['type'] as String;
    final opening = await getOpeningBalance(accountId);
    final transactions = await getAccountTransactions(accountId);

    double receivable = 0;
    double payable = 0;

    if (opening != null) {
      final amount = (opening['amount'] as num).toDouble();

      if (opening['balance_type'] == 'receivable') {
        receivable = amount;
      } else {
        payable = amount;
      }
    }

    for (final transaction in transactions) {
      final amount = (transaction['amount'] as num).toDouble();
      final transactionType = transaction['type'] as String;

      if (type == 'worker') {
        if (transactionType == 'majdoori') {
          payable += amount;
        } else if (transactionType == 'paid') {
          payable -= amount;
        }
      } else {
        if (transactionType == 'received') {
          receivable -= amount;
        } else if (transactionType == 'paid') {
          receivable += amount;
        }
      }
    }

    // Prevent negative balances from appearing in the wrong category.
    if (receivable < 0) {
      payable += receivable.abs();
      receivable = 0;
    }

    if (payable < 0) {
      receivable += payable.abs();
      payable = 0;
    }

    return {
      'receivable': receivable,
      'payable': payable,
    };
  }

  // Calculate total balances for dashboard
  Future<Map<String, double>> getOverallBalances() async {
    final accounts = await getAccounts();

    double totalReceivable = 0;
    double totalPayable = 0;

    for (final account in accounts) {
      final balance = await getAccountBalance(
        account['id'] as int,
      );

      totalReceivable += balance['receivable']!;
      totalPayable += balance['payable']!;
    }

    return {
      'receivable': totalReceivable,
      'payable': totalPayable,
    };
  }
}
