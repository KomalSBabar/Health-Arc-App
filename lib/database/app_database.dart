
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class AppDatabase {
  AppDatabase._privateConstructor();

  static final AppDatabase instance =
      AppDatabase._privateConstructor();

  static const String expenseTable = 'expense_transactions';

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'personal_tracker.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $expenseTable (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT,
        amount REAL NOT NULL,
        direction TEXT NOT NULL,
        source_type TEXT NOT NULL,
        date TEXT NOT NULL,
        transaction_id TEXT,
        bank_name TEXT,
        account_number TEXT
      )
    ''');
  }

  // Convert model JSON fields into SQLite column names.
  Map<String, dynamic> _toDatabaseMap(
    Map<String, dynamic> transaction,
  ) {
    final String rawType =
        (transaction['type'] ?? '').toString();

    final bool isLegacySource =
        rawType == 'Manual' || rawType == 'Online';

    return {
      'id': transaction['id'],
      'title': transaction['title'],
      'category': transaction['category'],
      'description': transaction['description'] ?? '',
      'amount': transaction['amount'],
      'direction': transaction['direction'] ??
          (isLegacySource
              ? transaction['transactionType'] ?? 'Paid'
              : rawType.isNotEmpty
                  ? rawType
                  : 'Paid'),
      'source_type': transaction['source_type'] ??
          transaction['sourceType'] ??
          (isLegacySource ? rawType : 'Manual'),
      'date': transaction['date'] is DateTime
          ? (transaction['date'] as DateTime).toIso8601String()
          : transaction['date'],
      'transaction_id': transaction['transaction_id'] ??
          transaction['transactionId'],
      'bank_name':
          transaction['bank_name'] ?? transaction['bankName'],
      'account_number':
          transaction['account_number'] ?? transaction['accountNumber'],
    };
  }

  // Convert SQLite column names back into model JSON fields.
  Map<String, dynamic> _fromDatabaseMap(
    Map<String, dynamic> transaction,
  ) {
    return {
      'id': transaction['id'],
      'title': transaction['title'],
      'category': transaction['category'],
      'description': transaction['description'] ?? '',
      'amount': transaction['amount'],
      'type': transaction['direction'],
      'sourceType': transaction['source_type'],
      'date': transaction['date'],
      'transactionId': transaction['transaction_id'],
      'bankName': transaction['bank_name'],
      'accountNumber': transaction['account_number'],
    };
  }

  // Insert a transaction.
  Future<int> insertTransaction(
    Map<String, dynamic> transaction,
  ) async {
    final db = await database;

    return await db.insert(
      expenseTable,
      _toDatabaseMap(transaction),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // Get all transactions.
  Future<List<Map<String, dynamic>>> getAllTransactions() async {
    final db = await database;

    final results = await db.query(
      expenseTable,
      orderBy: 'date DESC',
    );

    return results.map(_fromDatabaseMap).toList();
  }

  // Update a transaction.
  Future<int> updateTransaction(
    String id,
    Map<String, dynamic> transaction,
  ) async {
    final db = await database;

    return await db.update(
      expenseTable,
      _toDatabaseMap(transaction),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Delete a transaction.
  Future<int> deleteTransaction(String id) async {
    final db = await database;

    return await db.delete(
      expenseTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Check whether a GPay transaction ID already exists.
  Future<bool> transactionExists(String transactionId) async {
    if (transactionId.trim().isEmpty) {
      return false;
    }

    final db = await database;

    final result = await db.query(
      expenseTable,
      columns: ['id'],
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
      limit: 1,
    );

    return result.isNotEmpty;
  }
}
