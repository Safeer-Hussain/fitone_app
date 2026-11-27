import 'package:fitone/domain/entities/barbell_plate.dart';
import 'package:fitone/domain/entities/barbell_warmup.dart';
import 'package:fitone/domain/entities/exercise.dart';
import 'package:fitone/domain/repositories/workout_repository.dart';
import 'package:fitone/presentation/exercise_workout/stores/workout_logger_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeWorkoutRepository implements WorkoutRepository {
  final List<WorkoutSession> savedSessions = [];

  @override
  Future<Exercise?> getExerciseById(String id) async => null;

  @override
  Future<List<Exercise>> getExercises({
    String? bodyPart,
    String? equipment,
    String? search,
    int page = 1,
    int limit = 60,
  }) async => [];

  @override
  Future<List<WorkoutSession>> getPastWorkouts() async => savedSessions;

  @override
  Future<List<WorkoutPlan>> getWorkoutPlans() async => [];

  @override
  Future<void> saveWorkoutPlan(WorkoutPlan plan) async {}

  @override
  Future<void> saveWorkoutSession(WorkoutSession session) async {
    savedSessions.add(session);
  }
}

void main() {
  group('BarbellWarmupCalculator Domain Unit Tests', () {
    test('Standard 100kg working weight generates exact 5-set ramp with plate breakdowns', () {
      final plan = BarbellWarmupCalculator.calculate(
        targetWeight: 100.0,
        workingReps: 5,
        barWeight: 20.0,
        unit: BarbellUnit.kg,
      );

      expect(plan.workingWeight, 100.0);
      expect(plan.workingReps, 5);
      expect(plan.focusLabel, 'Strength & Power');
      expect(plan.warmupSets.length, 5);

      // W1: Empty Bar x 10
      final w1 = plan.warmupSets[0];
      expect(w1.percentageDisplay, 'Bar');
      expect(w1.weight, 20.0);
      expect(w1.reps, 10);
      expect(w1.isEmptyBar, isTrue);
      expect(w1.formattedPlateSummary, 'Empty Bar');

      // W2: 40% (40kg) x 5 -> 1x 10kg per side
      final w2 = plan.warmupSets[1];
      expect(w2.percentageDisplay, '40%');
      expect(w2.weight, 40.0);
      expect(w2.reps, 5);
      expect(w2.plateResult.platesPerSide.length, 1);
      expect(w2.plateResult.platesPerSide.first.plate.weight, 10.0);
      expect(w2.plateResult.platesPerSide.first.count, 1);

      // W3: 60% (60kg) x 3 -> 1x 20kg per side
      final w3 = plan.warmupSets[2];
      expect(w3.percentageDisplay, '60%');
      expect(w3.weight, 60.0);
      expect(w3.reps, 3);
      expect(w3.plateResult.platesPerSide.first.plate.weight, 20.0);

      // W4: 75% (75kg) x 2 -> 1x 25kg + 1x 2.5kg per side
      final w4 = plan.warmupSets[3];
      expect(w4.percentageDisplay, '75%');
      expect(w4.weight, 75.0);
      expect(w4.reps, 2);
      expect(w4.plateResult.platesPerSide[0].plate.weight, 25.0);
      expect(w4.plateResult.platesPerSide[1].plate.weight, 2.5);

      // W5: 85% (85kg) x 1 -> 1x 25kg + 1x 5kg + 1x 2.5kg per side
      final w5 = plan.warmupSets[4];
      expect(w5.percentageDisplay, '85%');
      expect(w5.weight, 85.0);
      expect(w5.reps, 1);
      expect(w5.plateResult.platesPerSide.length, 3);
      expect(w5.plateResult.loadedWeightPerSide, 32.5);

      // Volume check: 20*10 + 40*5 + 60*3 + 75*2 + 85*1 = 815.0 kg
      expect(plan.totalWarmupVolume, 815.0);
      expect(plan.targetWorkingVolume, 500.0);
    });

    test('Odd working weight (140kg) rounds increments to achievable 2.5kg barbell steps', () {
      final plan = BarbellWarmupCalculator.calculate(
        targetWeight: 140.0,
        workingReps: 3,
        barWeight: 20.0,
        unit: BarbellUnit.kg,
      );

      expect(plan.focusLabel, 'Max Strength & Peaking');
      // 40% of 140 = 56 -> snaps to 55.0
      expect(plan.warmupSets[1].weight, 55.0);
      // 60% of 140 = 84 -> snaps to 85.0
      expect(plan.warmupSets[2].weight, 85.0);
      // 75% of 140 = 105 -> exact 105.0
      expect(plan.warmupSets[3].weight, 105.0);
      // 85% of 140 = 119 -> snaps to 120.0
      expect(plan.warmupSets[4].weight, 120.0);

      for (final s in plan.warmupSets) {
        expect(s.plateResult.isExact, isTrue);
      }
    });

    test('Light working weight floors stages safely at empty bar without negative plates', () {
      final plan = BarbellWarmupCalculator.calculate(
        targetWeight: 40.0,
        workingReps: 10,
        barWeight: 20.0,
        unit: BarbellUnit.kg,
      );

      expect(plan.focusLabel, 'Hypertrophy & Volume');
      // 40% of 40 = 16kg -> floored to 20kg bar weight
      expect(plan.warmupSets[1].weight, 20.0);
      expect(plan.warmupSets[1].isFlooredToBar, isTrue);
      expect(plan.warmupSets[2].weight, 25.0);
      expect(plan.warmupSets[3].weight, 30.0);
      expect(plan.warmupSets[4].weight, 35.0);

      // Sub-bar target still yields safe empty bar ramp
      final subBarPlan = BarbellWarmupCalculator.calculate(
        targetWeight: 15.0,
        workingReps: 15,
        barWeight: 20.0,
      );
      expect(subBarPlan.focusLabel, 'Muscular Endurance');
      for (final s in subBarPlan.warmupSets) {
        expect(s.weight, 20.0);
      }
    });

    test('Imperial LBS calculation uses 45lb bar and exact 5lb increments', () {
      final plan = BarbellWarmupCalculator.calculate(
        targetWeight: 225.0,
        workingReps: 5,
        barWeight: 45.0,
        unit: BarbellUnit.lbs,
      );

      expect(plan.unitLabel, 'lbs');
      expect(plan.warmupSets[0].weight, 45.0); // Empty bar
      expect(plan.warmupSets[1].weight, 90.0); // 40% = 90lb exact
      expect(
        plan.warmupSets[2].weight,
        135.0,
      ); // 60% = 135lb exact (1x 45/side)
      expect(
        plan.warmupSets[2].plateResult.platesPerSide.first.plate.weight,
        45.0,
      );
      expect(plan.warmupSets[3].weight, 170.0); // 75% = 168.75 -> 170lb
      expect(plan.warmupSets[4].weight, 190.0); // 85% = 191.25 -> 190lb
      expect(plan.summaryDescription, contains('Fitone Barbell Warmup Ramp'));
    });

    test(
      'Women 15kg bar specification adjusts ramp baseline and plate breakdown',
      () {
        final plan = BarbellWarmupCalculator.calculate(
          targetWeight: 65.0,
          workingReps: 6,
          barWeight: 15.0,
          unit: BarbellUnit.kg,
        );

        expect(plan.warmupSets[0].weight, 15.0);
        expect(plan.warmupSets[0].isEmptyBar, isTrue);
        expect(
          plan.workingSetPlateResult.platesPerSide.first.plate.weight,
          25.0,
        );
      },
    );
  });

  group('WorkoutLoggerStore Warmup Sequence Integration Tests', () {
    late WorkoutLoggerStore loggerStore;
    late _FakeWorkoutRepository repo;

    setUp(() {
      repo = _FakeWorkoutRepository();
      loggerStore = WorkoutLoggerStore(workoutRepository: repo);
    });

    tearDown(() {
      loggerStore.stopRestTimer();
    });

    test('addWarmupSequence appends 5 SetType.warmup sets to active session and starts warmup rest timer on completion', () {
      final plan = BarbellWarmupCalculator.calculate(
        targetWeight: 100.0,
        workingReps: 5,
        unit: BarbellUnit.kg,
      );

      loggerStore.addWarmupSequence(exerciseId: 'ex_squat', plan: plan);

      expect(loggerStore.activeSession, isNotNull);
      expect(loggerStore.activeSession!.sets.length, 5);
      expect(loggerStore.activeSession!.sets[0].setType, SetType.warmup);
      expect(loggerStore.activeSession!.sets[0].tagLabel, 'Warmup • Bar');
      expect(loggerStore.activeSession!.sets[0].weightKg, 20.0);
      expect(loggerStore.activeSession!.sets[0].reps, 10);
      expect(loggerStore.activeSession!.sets[4].tagLabel, 'Warmup • 85%');
      expect(loggerStore.activeSession!.sets[4].weightKg, 85.0);
      expect(loggerStore.activeSession!.sets[4].reps, 1);

      // Completing first warmup set schedules 45s rest
      loggerStore.toggleSetCompletion(0);
      expect(loggerStore.isRestTimerRunning, isTrue);
      expect(loggerStore.restTimeTotal, 45);
    });

    test('addWarmupSequence converts LBS plan weights accurately to KG', () {
      final plan = BarbellWarmupCalculator.calculate(
        targetWeight: 225.0,
        workingReps: 5,
        barWeight: 45.0,
        unit: BarbellUnit.lbs,
      );

      loggerStore.addWarmupSequence(exerciseId: 'ex_bench', plan: plan);
      final w1Kg = loggerStore.activeSession!.sets[0].weightKg;
      expect(w1Kg, closeTo(20.41, 0.05));
    });
  });
}
