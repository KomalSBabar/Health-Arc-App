
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense_transaction.dart';
import 'app_database.dart';

class ExpenseMigration {
  static const String _legacyKey = 'expense_transactions';
  static const String _migrationKey =
      'expense_transactions_sqlite_migration_v1';

  static Future<int> migrateLegacyTransactions() async {
    final prefs = await SharedPreferences.getInstance();

    // Avoid repeating a migration that has already completed.
    if (prefs.getBool(_migrationKey) == true) {
      return 0;
    }

    // Read the old SharedPreferences data.
    final savedData = prefs.getString(_legacyKey);

    if (savedData == null || savedData.trim().isEmpty) {
      return 0;
    }

    final decodedData = jsonDecode(savedData);

    if (decodedData is! List) {
      throw const FormatException(
        'Invalid expense transaction data.',
      );
    }

    final database = AppDatabase.instance;

    // Find records already present in SQLite.
    // This also makes retrying after an interrupted migration safer.
    final existingTransactions = await database.getAllTransactions();

    final existingIds = existingTransactions
        .map((transaction) => transaction['id']?.toString())
        .whereType<String>()
        .toSet();

    int importedCount = 0;

    for (int i = 0; i < decodedData.length; i++) {
      final rawTransaction =
          Map<String, dynamic>.from(decodedData[i] as Map);

      // Older sample transactions may not have an ID.
      // Generate a repeatable ID so an interrupted migration
      // can safely resume without importing the same record again.
      final existingId = rawTransaction['id']?.toString();

      if (existingId == null || existingId.isEmpty) {
        rawTransaction['id'] = 'legacy_expense_$i';
      }

      final transaction =
          ExpenseTransaction.fromJson(rawTransaction);

      if (existingIds.contains(transaction.id)) {
        continue;
      }

      await database.insertTransaction(transaction.toJson());

      existingIds.add(transaction.id);
      importedCount++;
    }

    // Mark migration complete only after all records are inserted.
    await prefs.setBool(_migrationKey, true);

    return importedCount;
  }
}
