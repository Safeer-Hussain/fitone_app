import 'dart:async';

import 'package:fitone/domain/entities/ring_telemetry.dart';
import 'package:fitone/domain/entities/sleep_debt.dart';
import 'package:fitone/domain/repositories/ring_repository.dart';
import 'package:fitone/domain/repositories/sleep_repository.dart';
import 'package:fitone/presentation/dashboard/stores/dashboard_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRingRepo implements RingRepository {
  final StreamController<RingTelemetry> _controller =
      StreamController<RingTelemetry>.broadcast();

  @override
  Future<List<RingDevice>> getDiscoveredDevices() async => [];

  @override
  Future<void> connectRing(String deviceId, String sdkType) async {}

  @override
  Future<void> disconnectRing() async {}

  @override
  Future<HardwareDiagnostics> getHardwareDiagnostics() async =>
      const HardwareDiagnostics(
        opticalPPG: 'OK',
        temperatureSensor: 'OK',
        sixAxisIMU: 'OK',
        bleTransceiver: 'OK',
        internalNAND: 'OK',
        batteryHealth: '100%',
      );

  @override
  Future<void> updateTelemetryRate(int intervalMs) async {}

  @override
  Stream<RingTelemetry> watchTelemetry() => _controller.stream;

  @override
  Future<List<RingTelemetry>> getHistoricalTelemetry({
    Duration duration = const Duration(hours: 24),
  }) async => [];

  void close() => _controller.close();
}

class _FakeSleepRepository implements SleepRepository {
  List<NightlySleepLog> logs = SleepDebtCalculator.generateDefault14DayLogs(
    referenceDate: DateTime(2026, 12, 19),
  );

  @override
  Future<List<NightlySleepLog>> getRecentSleepLogs({int days = 14}) async {
    final sorted = List<NightlySleepLog>.from(logs)
      ..sort((a, b) => a.dateStr.compareTo(b.dateStr));
    if (sorted.length <= days) return sorted;
    return sorted.sublist(sorted.length - days);
  }

  @override
  Future<void> upsertSleepLog(NightlySleepLog log) async {
    final idx = logs.indexWhere((l) => l.dateStr == log.dateStr);
    if (idx != -1) {
      logs[idx] = log;
    } else {
      logs.add(log);
    }
  }

  @override
  Future<void> resetToDefaultSeed() async {
    logs = SleepDebtCalculator.generateDefault14DayLogs(
      referenceDate: DateTime(2026, 12, 19),
    );
  }
}

void main() {
  group('NightlySleepLog & SleepDebtCalculator Unit Tests', () {
    test(
      'NightlySleepLog SQLite map roundtrip preserves all biometric fields',
      () {
        final log = NightlySleepLog(
          id: 'sleep_2026-12-19',
          dateStr: '2026-12-19',
          hoursSlept: 7.4,
          deepHours: 1.7,
          remHours: 1.6,
          sleepEfficiencyPct: 91,
          hrvMs: 72,
          timestamp: DateTime(2026, 12, 19, 7, 0),
        );

        final reconstructed = NightlySleepLog.fromMap(log.toMap());

        expect(reconstructed.id, equals(log.id));
        expect(reconstructed.dateStr, equals('2026-12-19'));
        expect(reconstructed.hoursSlept, equals(7.4));
        expect(reconstructed.deepHours, equals(1.7));
        expect(reconstructed.remHours, equals(1.6));
        expect(reconstructed.sleepEfficiencyPct, equals(91));
        expect(reconstructed.hrvMs, equals(72));
        expect(log.deltaFromBaseline(8.0), equals(-0.6));
        expect(log.debtHours(8.0), equals(0.6));
        expect(log.surplusHours(8.0), equals(0.0));
      },
    );

    test(
      'Default 14-day sleep logs compute exact 5.5h debt against 8.0h baseline',
      () {
        final logs = SleepDebtCalculator.generateDefault14DayLogs(
          referenceDate: DateTime(2026, 12, 19),
        );

        expect(logs.length, equals(14));
        final report = SleepDebtCalculator.calculate(
          logs: logs,
          baselineHours: 8.0,
        );

        expect(report.nightlyLogs.length, equals(14));
        expect(report.cumulativeDebtHours, equals(5.5));
        expect(report.netBalanceHours, equals(-5.5));
        expect(report.severity, equals(SleepDebtSeverity.mild));
        expect(report.severityLabel, equals('Mild Sleep Debt'));
        expect(report.cognitivePerformancePct, equals(86.3));
        expect(report.reactionLatencyDeltaMs, equals(25));
        expect(report.muscularRecoveryPct, equals(83.5));
        expect(report.estimatedReadinessImpact, equals(-7));
        expect(report.recommendedCatchupMinutesPerNight, equals(47));
        expect(
          report.summaryReportText,
          contains('14-Day Biometric Sleep Debt'),
        );
      },
    );

    test('14 nights meeting 8.0h baseline results in 0.0h debt and optimal scores', () {
      final logs = List.generate(14, (i) {
        final date = DateTime(2026, 12, 6 + i);
        final dateStr =
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        return NightlySleepLog(
          id: 'sleep_$dateStr',
          dateStr: dateStr,
          hoursSlept: 8.0,
          deepHours: 1.9,
          remHours: 1.7,
          sleepEfficiencyPct: 94,
          hrvMs: 75,
          timestamp: date,
        );
      });

      final report = SleepDebtCalculator.calculate(
        logs: logs,
        baselineHours: 8.0,
      );

      expect(report.cumulativeDebtHours, equals(0.0));
      expect(report.netBalanceHours, equals(0.0));
      expect(report.severity, equals(SleepDebtSeverity.optimal));
      expect(report.cognitivePerformancePct, equals(100.0));
      expect(report.muscularRecoveryPct, equals(100.0));
      expect(report.estimatedReadinessImpact, equals(0));
      expect(report.deficitNightsCount, equals(0));
      expect(report.optimalNightsCount, equals(14));
    });

    test('Chronic 6.5h sleep across 14 nights produces 21.0h severe debt and high recovery suppression', () {
      final logs = List.generate(14, (i) {
        final date = DateTime(2026, 12, 6 + i);
        final dateStr =
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        return NightlySleepLog(
          id: 'sleep_$dateStr',
          dateStr: dateStr,
          hoursSlept: 6.5,
          deepHours: 1.3,
          remHours: 1.2,
          sleepEfficiencyPct: 82,
          hrvMs: 52,
          timestamp: date,
        );
      });

      final report = SleepDebtCalculator.calculate(
        logs: logs,
        baselineHours: 8.0,
      );

      expect(report.cumulativeDebtHours, equals(21.0));
      expect(report.grossDeficitHours, equals(21.0));
      expect(report.severity, equals(SleepDebtSeverity.severe));
      expect(report.severityLabel, equals('Severe Sleep Deficit'));
      expect(report.cognitivePerformancePct, equals(47.5));
      expect(report.muscularRecoveryPct, equals(40.0));
      expect(report.estimatedReadinessImpact, equals(-25));
      expect(report.muscularImpactSummary, contains('catabolic strain'));
    });

    test('Surplus nights offset deficit balance and window trims to most recent 14 days', () {
      // 20 days: first 6 days are 5.0h, last 14 days are 9.0h -> window skips first 6 days
      final logs = List.generate(20, (i) {
        final date = DateTime(2026, 12, 1 + i);
        final dateStr =
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        final hours = i < 6 ? 5.0 : 9.0;
        return NightlySleepLog(
          id: 'sleep_$dateStr',
          dateStr: dateStr,
          hoursSlept: hours,
          deepHours: 1.8,
          remHours: 1.7,
          timestamp: date,
        );
      });

      final report = SleepDebtCalculator.calculate(
        logs: logs,
        baselineHours: 8.0,
        windowDays: 14,
      );

      expect(report.nightlyLogs.length, equals(14));
      expect(report.cumulativeDebtHours, equals(0.0));
      expect(report.netBalanceHours, equals(14.0));
      expect(report.recoveryCreditHours, equals(14.0));
      expect(report.severity, equals(SleepDebtSeverity.optimal));
    });
  });

  group('DashboardStore Biometric Sleep Debt Integration Tests', () {
    late _FakeRingRepo ringRepo;
    late _FakeSleepRepository sleepRepo;
    late DashboardStore store;

    setUp(() async {
      ringRepo = _FakeRingRepo();
      sleepRepo = _FakeSleepRepository();
      store = DashboardStore(
        ringRepository: ringRepo,
        sleepRepository: sleepRepo,
      );
      store.initialize();
      await store.loadSleepHistory();
    });

    tearDown(() {
      store.dispose();
      ringRepo.close();
    });

    test(
      'Loads 14-day sleep history and initializes cumulative debt cleanly',
      () {
        expect(store.sleepLogs.length, equals(14));
        expect(store.sleepBaselineHours, equals(8.0));
        expect(store.sleepDebtReport.cumulativeDebtHours, equals(5.5));
      },
    );

    test('setSleepBaselineHours recalculates cumulative debt dynamically', () {
      // Lowering baseline from 8.0 to 7.0 across 14 days (total slept = 106.5h vs 98.0h target -> 0h debt)
      store.setSleepBaselineHours(7.0);
      expect(store.sleepBaselineHours, equals(7.0));
      expect(store.sleepDebtReport.cumulativeDebtHours, equals(0.0));
      expect(store.sleepDebtReport.netBalanceHours, equals(8.5));

      // Raising baseline to 8.5 across 14 days (119.0h target vs 106.5h slept -> 12.5h severe debt)
      store.setSleepBaselineHours(8.5);
      expect(store.sleepDebtReport.cumulativeDebtHours, equals(12.5));
      expect(store.sleepDebtReport.severity, equals(SleepDebtSeverity.severe));
    });

    test('logNightlySleep persists updated night to SQLite repository and recalculates debt', () async {
      final latestDate =
          store.sleepLogs.last.dateStr; // 2026-12-19 currently 7.8h
      // Reduce today's sleep from 7.8h to 5.8h -> adds 2.0h debt (5.5 + 2.0 = 7.5h moderate debt)
      await store.logNightlySleep(
        dateStr: latestDate,
        hoursSlept: 5.8,
        sleepEfficiencyPct: 81,
      );

      expect(store.sleepDebtReport.cumulativeDebtHours, equals(7.5));
      expect(
        store.sleepDebtReport.severity,
        equals(SleepDebtSeverity.moderate),
      );

      final repoLogs = await sleepRepo.getRecentSleepLogs();
      final updatedInRepo = repoLogs.firstWhere((l) => l.dateStr == latestDate);
      expect(updatedInRepo.hoursSlept, equals(5.8));
      expect(updatedInRepo.sleepEfficiencyPct, equals(81));

      // Reset recovers defaults
      await store.resetSleepLogsToDefault();
      expect(store.sleepDebtReport.cumulativeDebtHours, equals(5.5));
    });
  });
}
