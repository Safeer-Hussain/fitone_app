import 'dart:async';

import 'package:fitone/core/di/injection.dart';
import 'package:fitone/core/theme/theme_store.dart';
import 'package:fitone/domain/entities/ring_telemetry.dart';
import 'package:fitone/domain/entities/sleep_debt.dart';
import 'package:fitone/domain/repositories/ring_repository.dart';
import 'package:fitone/domain/repositories/sleep_repository.dart';
import 'package:fitone/presentation/dashboard/stores/dashboard_store.dart';
import 'package:fitone/presentation/dashboard/views/dashboard_view.dart';
import 'package:fitone/presentation/dashboard/widgets/sleep_architecture_card.dart';
import 'package:fitone/presentation/dashboard/widgets/sleep_debt_card.dart';
import 'package:fitone/presentation/dashboard/widgets/sleep_debt_sheet.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockRingRepo implements RingRepository {
  final StreamController<RingTelemetry> _controller =
      StreamController<RingTelemetry>.broadcast();

  @override
  Future<List<RingDevice>> getDiscoveredDevices() async => [
    const RingDevice(
      id: 'AURA-01',
      name: 'AuraRing Pro v2',
      sdk: 'SDK_A',
      battery: 90,
      firmware: 'v2.4.1',
      rssi: -52,
      isConnected: true,
    ),
  ];

  @override
  Future<void> connectRing(String deviceId, String sdkType) async {}

  @override
  Future<void> disconnectRing() async {}

  @override
  Future<HardwareDiagnostics> getHardwareDiagnostics() async =>
      const HardwareDiagnostics(
        opticalPPG: 'PASSED',
        temperatureSensor: 'PASSED',
        sixAxisIMU: 'NORMAL',
        bleTransceiver: 'OPTIMAL',
        internalNAND: 'HEALTHY',
        batteryHealth: '99%',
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

class _MockSleepRepo implements SleepRepository {
  List<NightlySleepLog> logs = SleepDebtCalculator.generateDefault14DayLogs(
    referenceDate: DateTime(2026, 12, 19),
  );

  @override
  Future<List<NightlySleepLog>> getRecentSleepLogs({int days = 14}) async =>
      List<NightlySleepLog>.from(logs);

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
  late _MockRingRepo ringRepo;
  late _MockSleepRepo sleepRepo;
  late DashboardStore store;

  setUp(() async {
    await sl.reset();
    ringRepo = _MockRingRepo();
    sleepRepo = _MockSleepRepo();
    sl.registerLazySingleton<ThemeStore>(() => ThemeStore());
    sl.registerLazySingleton<RingRepository>(() => ringRepo);
    sl.registerLazySingleton<SleepRepository>(() => sleepRepo);
    store = DashboardStore(
      ringRepository: ringRepo,
      sleepRepository: sleepRepo,
    );
    sl.registerLazySingleton<DashboardStore>(() => store);
    await store.loadSleepHistory();
  });

  tearDown(() async {
    store.dispose();
    ringRepo.close();
    await sl.reset();
  });

  Widget buildTestApp(Widget child, {ThemeData? theme}) {
    final resolved = theme ?? ThemeData.dark(useMaterial3: true);
    return MaterialApp(
      key: ValueKey('app_${resolved.brightness.name}_${child.runtimeType}'),
      theme: resolved,
      home: Scaffold(body: child),
    );
  }

  void setupPortrait(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  void setupLandscape(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('SleepDebtCard & SleepArchitectureCard Entry Point Tests', () {
    testWidgets(
      'SleepDebtCard displays 14-day cumulative sleep debt and opens calculator sheet on tap',
      (tester) async {
        setupPortrait(tester);
        await tester.pumpWidget(buildTestApp(SleepDebtCard(store: store)));
        await tester.pumpAndSettle();

        expect(find.text('14-DAY SLEEP DEBT'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('card_sleep_debt_value')),
          findsOneWidget,
        );
        expect(find.text('5.5h'), findsOneWidget);
        expect(find.text('Mild Sleep Debt'), findsOneWidget);
        expect(find.text('86%'), findsOneWidget);
        expect(find.text('84%'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('card_biometric_sleep_debt')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Biometric Sleep Debt Calculator'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('SleepArchitectureCard 14d Debt chip opens SleepDebtSheet', (
      tester,
    ) async {
      setupPortrait(tester);
      await tester.pumpWidget(
        buildTestApp(SleepArchitectureCard(store: store)),
      );
      await tester.pumpAndSettle();

      final chipFinder = find.byKey(
        const ValueKey('chip_open_sleep_debt_from_arch'),
      );
      expect(chipFinder, findsOneWidget);
      await tester.tap(chipFinder);
      await tester.pumpAndSettle();

      expect(find.text('Biometric Sleep Debt Calculator'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('SleepDebtSheet Interactive Calculator & Validation Tests', () {
    testWidgets(
      'Renders 14-day sleep debt readout, baseline selector, cognitive/muscular bars, and BarChart',
      (tester) async {
        setupPortrait(tester);
        await tester.pumpWidget(buildTestApp(SleepDebtSheet(store: store)));
        await tester.pumpAndSettle();

        expect(find.text('Biometric Sleep Debt Calculator'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('text_cumulative_sleep_debt')),
          findsOneWidget,
        );
        expect(find.text('5.5 hrs'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('badge_sleep_debt_severity')),
          findsOneWidget,
        );
        expect(find.text('Cognitive Vigilance & Focus'), findsOneWidget);
        expect(find.text('Muscular & Anabolic Repair'), findsOneWidget);
        expect(find.byType(BarChart), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Selecting baseline ChoiceChips recalculates cumulative debt and updates severity',
      (tester) async {
        setupPortrait(tester);
        await tester.pumpWidget(buildTestApp(SleepDebtSheet(store: store)));
        await tester.pumpAndSettle();

        // Tap 7.0h baseline -> surplus sleep clears debt to 0.0 hrs
        final chip70 = find.byKey(const ValueKey('chip_baseline_7.0'));
        await tester.ensureVisible(chip70);
        await tester.tap(chip70);
        await tester.pumpAndSettle();

        expect(find.text('0.0 hrs'), findsOneWidget);
        expect(find.text('Balanced & Restored'), findsOneWidget);

        // Tap 8.5h baseline -> raises cumulative debt to 12.5 hrs (Severe)
        final chip85 = find.byKey(const ValueKey('chip_baseline_8.5'));
        await tester.ensureVisible(chip85);
        await tester.tap(chip85);
        await tester.pumpAndSettle();

        expect(find.text('12.5 hrs'), findsOneWidget);
        expect(find.text('Severe Sleep Deficit'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Log Nightly Sleep dialog validates inline errors and persists updated sleep log',
      (tester) async {
        setupPortrait(tester);
        await tester.pumpWidget(buildTestApp(SleepDebtSheet(store: store)));
        await tester.pumpAndSettle();

        // Open dialog by tapping first recent night row
        final firstNightRow = find.byKey(
          ValueKey('sleep_night_row_${store.sleepLogs.last.dateStr}'),
        );
        await tester.ensureVisible(firstNightRow);
        await tester.tap(firstNightRow);
        await tester.pumpAndSettle();

        expect(find.textContaining('Log Nightly Sleep'), findsOneWidget);

        // Enter invalid duration (25 hours) -> triggers inline validation error
        await tester.enterText(
          find.byKey(const ValueKey('field_sleep_hours_input')),
          '25',
        );
        await tester.tap(find.byKey(const ValueKey('btn_save_sleep_log')));
        await tester.pumpAndSettle();

        expect(
          find.text('Enter sleep duration between 0.5 and 16.0 hrs.'),
          findsOneWidget,
        );

        // Enter valid duration 5.8h -> saves and updates cumulative debt from 5.5 to 7.5 hrs
        await tester.enterText(
          find.byKey(const ValueKey('field_sleep_hours_input')),
          '5.8',
        );
        await tester.tap(find.byKey(const ValueKey('btn_save_sleep_log')));
        await tester.pumpAndSettle();

        expect(store.sleepDebtReport.cumulativeDebtHours, equals(7.5));
        expect(find.text('7.5 hrs'), findsOneWidget);
        expect(find.text('Moderate Sleep Debt'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Copy Sleep Debt Report and Reset 14d buttons execute store & clipboard actions',
      (tester) async {
        setupPortrait(tester);
        await tester.pumpWidget(buildTestApp(SleepDebtSheet(store: store)));
        await tester.pumpAndSettle();

        final copyBtn = find.byKey(
          const ValueKey('btn_copy_sleep_debt_report'),
        );
        await tester.ensureVisible(copyBtn);
        await tester.tap(copyBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('14-day sleep debt report copied to clipboard'),
          findsOneWidget,
        );

        final resetBtn = find.byKey(const ValueKey('btn_reset_sleep_window'));
        await tester.ensureVisible(resetBtn);
        await tester.tap(resetBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Reset 14-day sleep window to telemetry baseline'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Landscape (800x360) & Light/Dark Theme Safety Tests', () {
    testWidgets(
      'SleepDebtSheet & DashboardView render cleanly on 800x360 landscape in both Light and Dark themes',
      (tester) async {
        setupLandscape(tester);

        for (final theme in [
          ThemeData.dark(useMaterial3: true),
          ThemeData.light(useMaterial3: true),
        ]) {
          await tester.pumpWidget(
            buildTestApp(SleepDebtSheet(store: store), theme: theme),
          );
          await tester.pumpAndSettle();
          expect(find.text('Biometric Sleep Debt Calculator'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            buildTestApp(const DashboardView(), theme: theme),
          );
          await tester.pumpAndSettle();
          expect(find.text('14-DAY SLEEP DEBT'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
