import '../entities/sleep_debt.dart';

abstract class SleepRepository {
  Future<List<NightlySleepLog>> getRecentSleepLogs({int days = 14});
  Future<void> upsertSleepLog(NightlySleepLog log);
  Future<void> resetToDefaultSeed();
}
