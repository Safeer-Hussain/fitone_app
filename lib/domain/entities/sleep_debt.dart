import 'dart:math' as math;

enum SleepDebtSeverity { optimal, mild, moderate, severe }

class NightlySleepLog {
  final String id;
  final String dateStr;
  final double hoursSlept;
  final double deepHours;
  final double remHours;
  final int sleepEfficiencyPct;
  final int hrvMs;
  final DateTime timestamp;

  const NightlySleepLog({
    required this.id,
    required this.dateStr,
    required this.hoursSlept,
    required this.deepHours,
    required this.remHours,
    this.sleepEfficiencyPct = 90,
    this.hrvMs = 64,
    required this.timestamp,
  });

  double deltaFromBaseline(double baselineHours) =>
      double.parse((hoursSlept - baselineHours).toStringAsFixed(2));

  double debtHours(double baselineHours) {
    final diff = baselineHours - hoursSlept;
    return diff > 0 ? double.parse(diff.toStringAsFixed(2)) : 0.0;
  }

  double surplusHours(double baselineHours) {
    final diff = hoursSlept - baselineHours;
    return diff > 0 ? double.parse(diff.toStringAsFixed(2)) : 0.0;
  }

  NightlySleepLog copyWith({
    String? id,
    String? dateStr,
    double? hoursSlept,
    double? deepHours,
    double? remHours,
    int? sleepEfficiencyPct,
    int? hrvMs,
    DateTime? timestamp,
  }) {
    return NightlySleepLog(
      id: id ?? this.id,
      dateStr: dateStr ?? this.dateStr,
      hoursSlept: hoursSlept ?? this.hoursSlept,
      deepHours: deepHours ?? this.deepHours,
      remHours: remHours ?? this.remHours,
      sleepEfficiencyPct: sleepEfficiencyPct ?? this.sleepEfficiencyPct,
      hrvMs: hrvMs ?? this.hrvMs,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  factory NightlySleepLog.fromMap(Map<String, dynamic> map) {
    return NightlySleepLog(
      id: map['id'] as String,
      dateStr: map['date_str'] as String,
      hoursSlept: (map['hours_slept'] as num).toDouble(),
      deepHours: (map['deep_hours'] as num?)?.toDouble() ?? 1.5,
      remHours: (map['rem_hours'] as num?)?.toDouble() ?? 1.5,
      sleepEfficiencyPct: (map['sleep_efficiency_pct'] as num?)?.toInt() ?? 90,
      hrvMs: (map['hrv_ms'] as num?)?.toInt() ?? 64,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (map['timestamp'] as num).toInt(),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date_str': dateStr,
      'hours_slept': hoursSlept,
      'deep_hours': deepHours,
      'rem_hours': remHours,
      'sleep_efficiency_pct': sleepEfficiencyPct,
      'hrv_ms': hrvMs,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }
}

class SleepDebtReport {
  final double baselineHours;
  final int windowDays;
  final List<NightlySleepLog> nightlyLogs;
  final double cumulativeDebtHours;
  final double grossDeficitHours;
  final double recoveryCreditHours;
  final double netBalanceHours;
  final double averageNightlyHours;
  final double averageDeepHours;
  final double averageRemHours;
  final int averageEfficiencyPct;
  final int deficitNightsCount;
  final int optimalNightsCount;
  final List<double> rollingDebtTrajectory;

  const SleepDebtReport({
    required this.baselineHours,
    required this.windowDays,
    required this.nightlyLogs,
    required this.cumulativeDebtHours,
    required this.grossDeficitHours,
    required this.recoveryCreditHours,
    required this.netBalanceHours,
    required this.averageNightlyHours,
    required this.averageDeepHours,
    required this.averageRemHours,
    required this.averageEfficiencyPct,
    required this.deficitNightsCount,
    required this.optimalNightsCount,
    required this.rollingDebtTrajectory,
  });

  SleepDebtSeverity get severity {
    if (cumulativeDebtHours <= 2.0) return SleepDebtSeverity.optimal;
    if (cumulativeDebtHours <= 6.0) return SleepDebtSeverity.mild;
    if (cumulativeDebtHours <= 12.0) return SleepDebtSeverity.moderate;
    return SleepDebtSeverity.severe;
  }

  String get severityLabel {
    switch (severity) {
      case SleepDebtSeverity.optimal:
        return 'Balanced & Restored';
      case SleepDebtSeverity.mild:
        return 'Mild Sleep Debt';
      case SleepDebtSeverity.moderate:
        return 'Moderate Sleep Debt';
      case SleepDebtSeverity.severe:
        return 'Severe Sleep Deficit';
    }
  }

  /// Cognitive psychomotor vigilance & focus capacity (%)
  double get cognitivePerformancePct => double.parse(
    (100.0 - (cumulativeDebtHours * 2.5)).clamp(45.0, 100.0).toStringAsFixed(1),
  );

  /// Projected reaction-time latency penalty in milliseconds
  int get reactionLatencyDeltaMs => (cumulativeDebtHours * 4.5).round();

  /// Muscular protein synthesis & anabolic repair efficiency (%)
  double get muscularRecoveryPct => double.parse(
    (100.0 - (cumulativeDebtHours * 3.0)).clamp(40.0, 100.0).toStringAsFixed(1),
  );

  /// Glycogen resynthesis and hypertrophy attenuation (%)
  double get anabolicSuppressionPct => double.parse(
    (cumulativeDebtHours * 1.8).clamp(0.0, 35.0).toStringAsFixed(1),
  );

  /// Estimated negative adjustment on biometric readiness score
  int get estimatedReadinessImpact {
    if (cumulativeDebtHours <= 1.0) return 0;
    return -(cumulativeDebtHours * 1.25).round().clamp(1, 25);
  }

  /// Extra nightly sleep hours required over the next 7 nights to clear debt
  double get recommendedCatchupPerNightHours => double.parse(
    (cumulativeDebtHours / 7.0).clamp(0.0, 2.0).toStringAsFixed(2),
  );

  int get recommendedCatchupMinutesPerNight =>
      (recommendedCatchupPerNightHours * 60).round();

  String get cognitiveImpactSummary {
    switch (severity) {
      case SleepDebtSeverity.optimal:
        return 'Prefrontal reaction latency (+${reactionLatencyDeltaMs}ms) and executive focus remain optimal for complex skill acquisition and high-RPE lifts.';
      case SleepDebtSeverity.mild:
        return 'Minor vigilance dip (-${(100 - cognitivePerformancePct).toStringAsFixed(1)}%, +${reactionLatencyDeltaMs}ms reaction delay). Schedule technical sets early in sessions.';
      case SleepDebtSeverity.moderate:
        return 'Noticeable executive fatigue (+${reactionLatencyDeltaMs}ms latency). Prioritize consistent sleep-wake anchors and avoid testing 1RM maximal singles.';
      case SleepDebtSeverity.severe:
        return 'Severe neuro-cognitive impairment (+${reactionLatencyDeltaMs}ms latency, ${cognitivePerformancePct.toStringAsFixed(0)}% capacity). Reduce CNS load and prioritize immediate sleep extension.';
    }
  }

  String get muscularImpactSummary {
    switch (severity) {
      case SleepDebtSeverity.optimal:
        return 'Nocturnal growth hormone pulses and myofibrillar protein synthesis operate at full anabolic efficiency (${muscularRecoveryPct.toStringAsFixed(0)}%).';
      case SleepDebtSeverity.mild:
        return 'Mild elevation in post-training cortisol (-${anabolicSuppressionPct.toStringAsFixed(1)}% glycogen resynthesis rate). Keep post-workout protein >= 40g.';
      case SleepDebtSeverity.moderate:
        return 'Compromised musculoskeletal tissue repair (${muscularRecoveryPct.toStringAsFixed(0)}% capacity). Cap working sets at RPE 8 and trim accessory volume by 20%.';
      case SleepDebtSeverity.severe:
        return 'High catabolic strain (-${anabolicSuppressionPct.toStringAsFixed(1)}% anabolic recovery). Transition to Zone 2 active recovery until cumulative debt falls below 6.0h.';
    }
  }

  String get recoveryPlanSummary {
    if (cumulativeDebtHours <= 0.5) {
      return 'Maintain ${baselineHours.toStringAsFixed(1)}h/night bedtime routine to lock in full CNS and muscular readiness.';
    }
    final mins = recommendedCatchupMinutesPerNight;
    final targetNightly = baselineHours + recommendedCatchupPerNightHours;
    return 'Add +$mins min/night (target ${targetNightly.toStringAsFixed(1)}h sleep) over the next 7 nights to extinguish ${cumulativeDebtHours.toStringAsFixed(1)}h cumulative debt.';
  }

  String get summaryReportText {
    final buf = StringBuffer();
    buf.writeln('Fitone ${nightlyLogs.length}-Day Biometric Sleep Debt Report');
    buf.writeln(
      'Baseline Target: ${baselineHours.toStringAsFixed(1)}h/night | Mean Rest: ${averageNightlyHours.toStringAsFixed(2)}h/night',
    );
    buf.writeln(
      'Cumulative Sleep Debt: ${cumulativeDebtHours.toStringAsFixed(2)} hrs ($severityLabel)',
    );
    buf.writeln(
      'Deficit Nights: $deficitNightsCount / ${nightlyLogs.length} | Gross Deficit: ${grossDeficitHours.toStringAsFixed(1)}h | Surplus Credit: +${recoveryCreditHours.toStringAsFixed(1)}h',
    );
    buf.writeln(
      'Cognitive Capacity: ${cognitivePerformancePct.toStringAsFixed(1)}% (+${reactionLatencyDeltaMs}ms vigilance latency)',
    );
    buf.writeln(
      'Muscular Recovery: ${muscularRecoveryPct.toStringAsFixed(1)}% (Readiness Adj: $estimatedReadinessImpact pts)',
    );
    buf.writeln('Protocol: $recoveryPlanSummary');
    return buf.toString().trim();
  }
}

class SleepDebtCalculator {
  static const double defaultBaselineHours = 8.0;
  static const int defaultWindowDays = 14;

  static SleepDebtReport calculate({
    required List<NightlySleepLog> logs,
    double baselineHours = defaultBaselineHours,
    int windowDays = defaultWindowDays,
  }) {
    final safeBaseline = double.parse(
      baselineHours.clamp(5.0, 12.0).toStringAsFixed(2),
    );
    final safeWindow = windowDays.clamp(1, 30);

    // Sort chronological oldest -> newest and keep at most safeWindow most recent nights
    final sorted = List<NightlySleepLog>.from(logs)
      ..sort((a, b) => a.dateStr.compareTo(b.dateStr));
    final windowed = sorted.length > safeWindow
        ? sorted.sublist(sorted.length - safeWindow)
        : sorted;

    if (windowed.isEmpty) {
      return SleepDebtReport(
        baselineHours: safeBaseline,
        windowDays: safeWindow,
        nightlyLogs: const [],
        cumulativeDebtHours: 0.0,
        grossDeficitHours: 0.0,
        recoveryCreditHours: 0.0,
        netBalanceHours: 0.0,
        averageNightlyHours: 0.0,
        averageDeepHours: 0.0,
        averageRemHours: 0.0,
        averageEfficiencyPct: 0,
        deficitNightsCount: 0,
        optimalNightsCount: 0,
        rollingDebtTrajectory: const [],
      );
    }

    double totalSlept = 0.0;
    double totalDeep = 0.0;
    double totalRem = 0.0;
    int totalEfficiency = 0;
    double grossDeficit = 0.0;
    double surplusCredit = 0.0;
    int deficitNights = 0;
    int optimalNights = 0;
    final trajectory = <double>[];
    double runningDebt = 0.0;

    for (final log in windowed) {
      totalSlept += log.hoursSlept;
      totalDeep += log.deepHours;
      totalRem += log.remHours;
      totalEfficiency += log.sleepEfficiencyPct;

      final diff = log.hoursSlept - safeBaseline;
      if (diff < -0.001) {
        final d = -diff;
        grossDeficit += d;
        deficitNights++;
      } else {
        surplusCredit += diff;
        optimalNights++;
      }

      // Clamped running trajectory tracks accumulated sleep debt night-by-night
      runningDebt = math.max(
        0.0,
        runningDebt + (safeBaseline - log.hoursSlept),
      );
      trajectory.add(double.parse(runningDebt.toStringAsFixed(2)));
    }

    final targetTotal = windowed.length * safeBaseline;
    final netBalance = double.parse(
      (totalSlept - targetTotal).toStringAsFixed(2),
    );
    final cumulativeDebt = netBalance < 0
        ? double.parse((-netBalance).toStringAsFixed(2))
        : 0.0;

    final count = windowed.length;
    return SleepDebtReport(
      baselineHours: safeBaseline,
      windowDays: safeWindow,
      nightlyLogs: List.unmodifiable(windowed),
      cumulativeDebtHours: cumulativeDebt,
      grossDeficitHours: double.parse(grossDeficit.toStringAsFixed(2)),
      recoveryCreditHours: double.parse(surplusCredit.toStringAsFixed(2)),
      netBalanceHours: netBalance,
      averageNightlyHours: double.parse(
        (totalSlept / count).toStringAsFixed(2),
      ),
      averageDeepHours: double.parse((totalDeep / count).toStringAsFixed(2)),
      averageRemHours: double.parse((totalRem / count).toStringAsFixed(2)),
      averageEfficiencyPct: (totalEfficiency / count).round(),
      deficitNightsCount: deficitNights,
      optimalNightsCount: optimalNights,
      rollingDebtTrajectory: List.unmodifiable(trajectory),
    );
  }

  /// Generates deterministic 14-day realistic athlete sleep history ending today.
  /// Total slept hours across 14 days = 106.5h vs 112.0h baseline -> 5.5h debt.
  static List<NightlySleepLog> generateDefault14DayLogs({
    DateTime? referenceDate,
  }) {
    final anchor = referenceDate ?? DateTime.now();
    // 14 chronological nightly sleep durations (oldest -> today), sum = 106.5h
    const nightlyHoursPattern = [
      7.8,
      7.5,
      6.9,
      8.1,
      7.4,
      7.6,
      8.4,
      8.2,
      7.3,
      7.1,
      7.6,
      6.8,
      8.0,
      7.8,
    ];

    final logs = <NightlySleepLog>[];
    for (var i = 0; i < nightlyHoursPattern.length; i++) {
      final daysAgo = nightlyHoursPattern.length - 1 - i;
      final nightDate = DateTime(
        anchor.year,
        anchor.month,
        anchor.day,
        7,
        0,
      ).subtract(Duration(days: daysAgo));
      final dateStr =
          '${nightDate.year}-${nightDate.month.toString().padLeft(2, '0')}-${nightDate.day.toString().padLeft(2, '0')}';
      final hours = nightlyHoursPattern[i];
      final deep = double.parse((hours * 0.23).toStringAsFixed(2));
      final rem = double.parse((hours * 0.21).toStringAsFixed(2));
      final eff = (84 + (hours - 6.5) * 4.5).round().clamp(78, 96);
      final hrv = (58 + (hours - 6.5) * 7.0).round().clamp(48, 86);

      logs.add(
        NightlySleepLog(
          id: 'sleep_$dateStr',
          dateStr: dateStr,
          hoursSlept: hours,
          deepHours: deep,
          remHours: rem,
          sleepEfficiencyPct: eff,
          hrvMs: hrv,
          timestamp: nightDate,
        ),
      );
    }

    return logs;
  }
}
