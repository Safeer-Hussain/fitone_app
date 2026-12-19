import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../../domain/entities/sleep_debt.dart';
import '../../domain/repositories/sleep_repository.dart';

class SleepRepositoryImpl implements SleepRepository {
  const SleepRepositoryImpl();

  @override
  Future<List<NightlySleepLog>> getRecentSleepLogs({int days = 14}) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'sleep_logs',
      orderBy: 'date_str DESC',
      limit: days,
    );

    if (rows.isEmpty) {
      await resetToDefaultSeed();
      final seededRows = await db.query(
        'sleep_logs',
        orderBy: 'date_str DESC',
        limit: days,
      );
      return seededRows.map((e) => NightlySleepLog.fromMap(e)).toList()
        ..sort((a, b) => a.dateStr.compareTo(b.dateStr));
    }

    return rows.map((e) => NightlySleepLog.fromMap(e)).toList()
      ..sort((a, b) => a.dateStr.compareTo(b.dateStr));
  }

  @override
  Future<void> upsertSleepLog(NightlySleepLog log) async {
    final db = await AppDatabase.instance.database;
    await db.insert(
      'sleep_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> resetToDefaultSeed() async {
    final db = await AppDatabase.instance.database;
    final defaults = SleepDebtCalculator.generateDefault14DayLogs();
    await db.transaction((txn) async {
      await txn.delete('sleep_logs');
      for (final log in defaults) {
        await txn.insert(
          'sleep_logs',
          log.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
