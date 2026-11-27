import 'barbell_plate.dart';

class WarmupStageTemplate {
  final int setNumber;
  final String label;
  final double percentage;
  final int reps;
  final int recommendedRestSeconds;
  final bool isEmptyBarStage;

  const WarmupStageTemplate({
    required this.setNumber,
    required this.label,
    required this.percentage,
    required this.reps,
    required this.recommendedRestSeconds,
    this.isEmptyBarStage = false,
  });
}

class BarbellWarmupSet {
  final int setNumber;
  final String label;
  final String shortLabel;
  final double percentage;
  final double rawTargetWeight;
  final double weight;
  final int reps;
  final int recommendedRestSeconds;
  final BarbellPlateResult plateResult;
  final bool isFlooredToBar;

  const BarbellWarmupSet({
    required this.setNumber,
    required this.label,
    required this.shortLabel,
    required this.percentage,
    required this.rawTargetWeight,
    required this.weight,
    required this.reps,
    required this.recommendedRestSeconds,
    required this.plateResult,
    this.isFlooredToBar = false,
  });

  bool get isEmptyBar => plateResult.platesPerSide.isEmpty;

  double get volume => double.parse((weight * reps).toStringAsFixed(2));

  String get percentageDisplay =>
      percentage <= 0 ? 'Bar' : '${(percentage * 100).round()}%';

  String get formattedPlateSummary {
    final unitStr = plateResult.unit == BarbellUnit.kg ? 'kg' : 'lbs';
    if (plateResult.platesPerSide.isEmpty) {
      return 'Empty Bar';
    }
    return plateResult.platesPerSide
        .map((p) => '${p.count}x ${p.plate.label}$unitStr')
        .join(', ');
  }
}

class BarbellWarmupPlan {
  final double workingWeight;
  final int workingReps;
  final double barWeight;
  final BarbellUnit unit;
  final List<BarbellWarmupSet> warmupSets;
  final BarbellPlateResult workingSetPlateResult;

  const BarbellWarmupPlan({
    required this.workingWeight,
    required this.workingReps,
    required this.barWeight,
    required this.unit,
    required this.warmupSets,
    required this.workingSetPlateResult,
  });

  double get totalWarmupVolume => double.parse(
    warmupSets.fold<double>(0.0, (sum, s) => sum + s.volume).toStringAsFixed(2),
  );

  double get targetWorkingVolume =>
      double.parse((workingWeight * workingReps).toStringAsFixed(2));

  int get totalRestSeconds =>
      warmupSets.fold<int>(0, (sum, s) => sum + s.recommendedRestSeconds);

  String get unitLabel => unit == BarbellUnit.kg ? 'kg' : 'lbs';

  String get focusLabel {
    if (workingReps <= 3) return 'Max Strength & Peaking';
    if (workingReps <= 6) return 'Strength & Power';
    if (workingReps <= 12) return 'Hypertrophy & Volume';
    return 'Muscular Endurance';
  }

  String get readinessGuidance {
    if (workingReps <= 3) {
      return 'Low-rep neural priming protocol: prioritize crisp bar speed on 60-85% singles and full 120s recovery before attempting your working weight.';
    }
    if (workingReps <= 6) {
      return 'Strength ramp protocol: progressive potentiation avoids pre-fatiguing fast-twitch fibers while greasing movement mechanics.';
    }
    if (workingReps <= 12) {
      return 'Hypertrophy preparation: progressive sets elevate synovial fluid temperature without depleting glycogen before working volume.';
    }
    return 'Metabolic endurance warmup: controlled tempo bar and light ramp sets prepare tendons for high-repetition working sets.';
  }

  String get summaryDescription {
    final buffer = StringBuffer();
    buffer.writeln(
      'Fitone Barbell Warmup Ramp (${workingWeight.toStringAsFixed(1)} $unitLabel x $workingReps reps | $focusLabel)',
    );
    buffer.writeln(
      'Barbell: ${barWeight.toStringAsFixed(1)} $unitLabel | Total Warmup Volume: ${totalWarmupVolume.toStringAsFixed(1)} $unitLabel',
    );
    for (final s in warmupSets) {
      final plateTxt = s.isEmptyBar
          ? 'Empty Bar'
          : '${s.formattedPlateSummary} / side';
      buffer.writeln(
        'W${s.setNumber} (${s.percentageDisplay}): ${s.weight.toStringAsFixed(1)} $unitLabel x ${s.reps} [$plateTxt] (Rest ${s.recommendedRestSeconds}s)',
      );
    }
    final workingPlates = workingSetPlateResult.platesPerSide.isEmpty
        ? 'Empty Bar'
        : '${workingSetPlateResult.platesPerSide.map((p) => '${p.count}x ${p.plate.label}$unitLabel').join(', ')} / side';
    buffer.writeln(
      'Working Set (100%): ${workingWeight.toStringAsFixed(1)} $unitLabel x $workingReps [$workingPlates]',
    );
    return buffer.toString().trim();
  }
}

class BarbellWarmupCalculator {
  static const List<WarmupStageTemplate> standardStages = [
    WarmupStageTemplate(
      setNumber: 1,
      label: 'Empty Bar',
      percentage: 0.0,
      reps: 10,
      recommendedRestSeconds: 45,
      isEmptyBarStage: true,
    ),
    WarmupStageTemplate(
      setNumber: 2,
      label: '40% Ramp',
      percentage: 0.40,
      reps: 5,
      recommendedRestSeconds: 60,
    ),
    WarmupStageTemplate(
      setNumber: 3,
      label: '60% Ramp',
      percentage: 0.60,
      reps: 3,
      recommendedRestSeconds: 75,
    ),
    WarmupStageTemplate(
      setNumber: 4,
      label: '75% Ramp',
      percentage: 0.75,
      reps: 2,
      recommendedRestSeconds: 90,
    ),
    WarmupStageTemplate(
      setNumber: 5,
      label: '85% Primer',
      percentage: 0.85,
      reps: 1,
      recommendedRestSeconds: 120,
    ),
  ];

  static BarbellWarmupPlan calculate({
    required double targetWeight,
    int workingReps = 5,
    double? barWeight,
    BarbellUnit unit = BarbellUnit.kg,
    List<BarbellPlate>? availablePlates,
    double? weightIncrement,
  }) {
    final defaultBar = unit == BarbellUnit.kg
        ? BarbellPlateCalculator.defaultBarWeightKg
        : BarbellPlateCalculator.defaultBarWeightLbs;
    final effectiveBar = double.parse(
      (barWeight ?? defaultBar).toStringAsFixed(4),
    );

    final pool = List<BarbellPlate>.from(
      availablePlates ??
          (unit == BarbellUnit.kg
              ? BarbellPlate.standardOlympicKg
              : BarbellPlate.standardOlympicLbs),
    ).where((p) => p.weight > 0).toList();

    final double smallestPlate = pool.isEmpty
        ? (unit == BarbellUnit.kg ? 1.25 : 2.5)
        : pool.map((p) => p.weight).reduce((a, b) => a < b ? a : b);

    final double effectiveIncrement =
        (weightIncrement != null && weightIncrement > 0)
        ? weightIncrement
        : double.parse((smallestPlate * 2.0).toStringAsFixed(4));

    final cleanTarget = double.parse(targetWeight.toStringAsFixed(4));
    final effectiveTarget = cleanTarget < effectiveBar
        ? effectiveBar
        : cleanTarget;
    final safeReps = workingReps.clamp(1, 50);

    final sets = <BarbellWarmupSet>[];

    for (final stage in standardStages) {
      final double rawWeight = stage.isEmptyBarStage
          ? effectiveBar
          : double.parse(
              (effectiveTarget * stage.percentage).toStringAsFixed(4),
            );

      double snappedWeight;
      bool floored = false;

      if (stage.isEmptyBarStage || rawWeight <= effectiveBar) {
        snappedWeight = effectiveBar;
        if (!stage.isEmptyBarStage && rawWeight < effectiveBar) {
          floored = true;
        }
      } else {
        final offsetFromBar = rawWeight - effectiveBar;
        var steps = (offsetFromBar / effectiveIncrement).round();
        if (steps < 0) steps = 0;
        snappedWeight = double.parse(
          (effectiveBar + (steps * effectiveIncrement)).toStringAsFixed(4),
        );

        if (snappedWeight > effectiveTarget) {
          final maxSteps =
              ((effectiveTarget - effectiveBar) / effectiveIncrement).floor();
          snappedWeight = double.parse(
            (effectiveBar +
                    ((maxSteps < 0 ? 0 : maxSteps) * effectiveIncrement))
                .toStringAsFixed(4),
          );
        }
      }

      final plateResult = BarbellPlateCalculator.calculate(
        targetWeight: snappedWeight,
        barWeight: effectiveBar,
        unit: unit,
        availablePlates: availablePlates,
      );

      sets.add(
        BarbellWarmupSet(
          setNumber: stage.setNumber,
          label: stage.label,
          shortLabel: stage.isEmptyBarStage
              ? 'Warmup • Bar'
              : 'Warmup • ${(stage.percentage * 100).round()}%',
          percentage: stage.percentage,
          rawTargetWeight: rawWeight,
          weight: plateResult.totalWeightLoaded,
          reps: stage.reps,
          recommendedRestSeconds: stage.recommendedRestSeconds,
          plateResult: plateResult,
          isFlooredToBar: floored,
        ),
      );
    }

    final workingPlateResult = BarbellPlateCalculator.calculate(
      targetWeight: cleanTarget,
      barWeight: effectiveBar,
      unit: unit,
      availablePlates: availablePlates,
    );

    return BarbellWarmupPlan(
      workingWeight: cleanTarget,
      workingReps: safeReps,
      barWeight: effectiveBar,
      unit: unit,
      warmupSets: List.unmodifiable(sets),
      workingSetPlateResult: workingPlateResult,
    );
  }
}
