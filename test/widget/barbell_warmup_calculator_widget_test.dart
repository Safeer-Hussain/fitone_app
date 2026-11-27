import 'package:fitone/core/di/injection.dart';
import 'package:fitone/core/theme/theme_store.dart';
import 'package:fitone/domain/entities/barbell_warmup.dart';
import 'package:fitone/domain/entities/exercise.dart';
import 'package:fitone/domain/repositories/workout_repository.dart';
import 'package:fitone/presentation/exercise_workout/stores/exercise_store.dart';
import 'package:fitone/presentation/exercise_workout/stores/workout_logger_store.dart';
import 'package:fitone/presentation/exercise_workout/views/exercise_detail_view.dart';
import 'package:fitone/presentation/exercise_workout/views/workout_logger_view.dart';
import 'package:fitone/presentation/exercise_workout/widgets/barbell_plate_calculator_sheet.dart';
import 'package:fitone/presentation/exercise_workout/widgets/barbell_warmup_calculator_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockWorkoutRepository implements WorkoutRepository {
  final List<Exercise> exercises = const [
    Exercise(
      id: 'ex_01',
      name: 'Barbell Flat Bench Press',
      bodyPart: 'Chest',
      equipment: 'Barbell',
      targetMuscles: 'Pectoralis Major, Triceps',
      instructions: 'Lower bar under control and press evenly.',
      difficulty: 'Intermediate',
    ),
  ];

  @override
  Future<Exercise?> getExerciseById(String id) async =>
      exercises.where((e) => e.id == id).firstOrNull;

  @override
  Future<List<Exercise>> getExercises({
    String? bodyPart,
    String? equipment,
    String? search,
    int page = 1,
    int limit = 60,
  }) async => exercises;

  @override
  Future<List<WorkoutSession>> getPastWorkouts() async => [];

  @override
  Future<List<WorkoutPlan>> getWorkoutPlans() async => [];

  @override
  Future<void> saveWorkoutPlan(WorkoutPlan plan) async {}

  @override
  Future<void> saveWorkoutSession(WorkoutSession session) async {}
}

void main() {
  late WorkoutLoggerStore loggerStore;
  late ExerciseStore exerciseStore;
  late _MockWorkoutRepository mockRepo;

  setUp(() async {
    await sl.reset();
    sl.registerLazySingleton<ThemeStore>(() => ThemeStore());
    mockRepo = _MockWorkoutRepository();
    sl.registerLazySingleton<WorkoutRepository>(() => mockRepo);
    loggerStore = WorkoutLoggerStore(workoutRepository: mockRepo);
    sl.registerLazySingleton<WorkoutLoggerStore>(() => loggerStore);
    exerciseStore = ExerciseStore(workoutRepository: mockRepo);
    sl.registerLazySingleton<ExerciseStore>(() => exerciseStore);
    await exerciseStore.loadExercises();
  });

  tearDown(() async {
    loggerStore.stopRestTimer();
    await sl.reset();
  });

  Widget createTestWidget(Widget child) {
    return MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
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

  group('BarbellWarmupCalculatorSheet Widget Tests', () {
    testWidgets(
      'Renders sheet with 100kg x 5 defaults and all 5 ramp-up warmup cards',
      (tester) async {
        setupPortrait(tester);
        await tester.pumpWidget(
          createTestWidget(
            const BarbellWarmupCalculatorSheet(
              initialWeight: 100.0,
              initialReps: 5,
              unit: 'kg',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Barbell Warmup Auto-Calculator'), findsOneWidget);
        expect(find.text('100.0'), findsOneWidget);
        expect(find.text('Strength & Power'), findsOneWidget);

        expect(find.byKey(const ValueKey('warmup_set_card_1')), findsOneWidget);
        expect(find.byKey(const ValueKey('warmup_set_card_2')), findsOneWidget);
        expect(find.byKey(const ValueKey('warmup_set_card_3')), findsOneWidget);
        expect(find.byKey(const ValueKey('warmup_set_card_4')), findsOneWidget);
        expect(find.byKey(const ValueKey('warmup_set_card_5')), findsOneWidget);

        expect(find.text('20.0 kg x 10 reps'), findsOneWidget);
        expect(find.text('40.0 kg x 5 reps'), findsOneWidget);
        expect(find.text('60.0 kg x 3 reps'), findsOneWidget);
        expect(find.text('75.0 kg x 2 reps'), findsOneWidget);
        expect(find.text('85.0 kg x 1 reps'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Selecting preset 140 kg and rep chip 10 reps updates ramp weights and focus label',
      (tester) async {
        setupPortrait(tester);
        await tester.pumpWidget(
          createTestWidget(
            const BarbellWarmupCalculatorSheet(
              initialWeight: 100.0,
              initialReps: 5,
              unit: 'kg',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final repChip10 = find.byKey(const ValueKey('chip_warmup_reps_10'));
        await tester.ensureVisible(repChip10);
        await tester.tap(repChip10);
        await tester.pumpAndSettle();
        expect(find.text('Hypertrophy & Volume'), findsOneWidget);

        final preset140 = find.byKey(const ValueKey('chip_warmup_preset_140'));
        await tester.ensureVisible(preset140);
        await tester.tap(preset140);
        await tester.pumpAndSettle();

        expect(find.text('140.0'), findsOneWidget);
        expect(find.text('120.0 kg x 1 reps'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Switching unit toggle swaps between KG and LBS dynamically', (
      tester,
    ) async {
      setupPortrait(tester);
      await tester.pumpWidget(
        createTestWidget(
          const BarbellWarmupCalculatorSheet(
            initialWeight: 100.0,
            initialReps: 5,
            unit: 'kg',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('btn_warmup_unit_toggle')));
      await tester.pumpAndSettle();

      expect(find.text('LBS'), findsOneWidget);
      expect(find.text('45lb Olympic'), findsOneWidget);
      expect(find.text('45.0 lbs x 10 reps'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Tapping Copy Plan copies formatted warmup breakdown and triggers feedback',
      (tester) async {
        setupPortrait(tester);
        await tester.pumpWidget(
          createTestWidget(
            const BarbellWarmupCalculatorSheet(
              initialWeight: 100.0,
              initialReps: 5,
              unit: 'kg',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final copyBtn = find.byKey(const ValueKey('btn_copy_warmup_plan'));
        await tester.ensureVisible(copyBtn);
        await tester.tap(copyBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Warmup progression copied to clipboard'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Tapping plate inspection opens BarbellPlateCalculatorSheet at exact warmup set weight',
      (tester) async {
        setupPortrait(tester);
        await tester.pumpWidget(
          createTestWidget(
            const BarbellWarmupCalculatorSheet(
              initialWeight: 100.0,
              initialReps: 5,
              unit: 'kg',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final inspectBtn = find.byKey(const ValueKey('btn_inspect_plates_w4'));
        await tester.ensureVisible(inspectBtn);
        await tester.tap(inspectBtn);
        await tester.pumpAndSettle();

        expect(find.text('Plate Loading Calculator'), findsOneWidget);
        expect(find.text('75.0'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Add to Session callback loads all 5 warmup sets into active WorkoutLoggerStore',
      (tester) async {
        setupPortrait(tester);
        BarbellWarmupPlan? appliedPlan;

        await tester.pumpWidget(
          createTestWidget(
            Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => BarbellWarmupCalculatorSheet.show(
                  ctx,
                  initialWeight: 120.0,
                  initialReps: 5,
                  unit: 'kg',
                  onApplyWarmupPlan: (plan) {
                    appliedPlan = plan;
                    loggerStore.addWarmupSequence(
                      exerciseId: 'ex_01',
                      plan: plan,
                    );
                  },
                ),
                child: const Text('Open Warmups'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Warmups'));
        await tester.pumpAndSettle();

        final applyBtn = find.byKey(const ValueKey('btn_apply_warmup_plan'));
        await tester.ensureVisible(applyBtn);
        await tester.tap(applyBtn);
        await tester.pumpAndSettle();

        expect(appliedPlan, isNotNull);
        expect(loggerStore.activeSession?.sets.length, 5);
        expect(loggerStore.activeSession?.sets.first.setType, SetType.warmup);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'WorkoutLoggerView opens Warmup Calculator inline and loads sets into list',
      (tester) async {
        setupPortrait(tester);
        await tester.pumpWidget(createTestWidget(const WorkoutLoggerView()));
        await tester.pumpAndSettle();

        final warmupBtn = find.byKey(
          const ValueKey('workout_warmup_inline_launcher'),
        );
        expect(warmupBtn, findsOneWidget);
        await tester.tap(warmupBtn);
        await tester.pumpAndSettle();

        expect(find.text('Barbell Warmup Auto-Calculator'), findsOneWidget);

        final applyBtn = find.byKey(const ValueKey('btn_apply_warmup_plan'));
        await tester.ensureVisible(applyBtn);
        await tester.tap(applyBtn);
        await tester.pumpAndSettle();

        expect(find.text('Warmup • Bar'), findsOneWidget);
        expect(find.text('Warmup • 85%'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ExerciseDetailView and BarbellPlateCalculatorSheet open Warmup Auto-Calculator cleanly',
      (tester) async {
        setupPortrait(tester);
        await tester.pumpWidget(
          createTestWidget(
            ExerciseDetailView(exercise: mockRepo.exercises.first),
          ),
        );
        await tester.pumpAndSettle();

        final detailBtn = find.byKey(
          const ValueKey('open_warmup_calculator_detail_button'),
        );
        expect(detailBtn, findsOneWidget);
        await tester.ensureVisible(detailBtn);
        await tester.tap(detailBtn);
        await tester.pumpAndSettle();

        expect(find.byType(BarbellWarmupCalculatorSheet), findsOneWidget);

        // Close warmup sheet, open Plate Calculator, launch warmup from header
        Navigator.of(tester.element(find.byType(BarbellWarmupCalculatorSheet)))
            .pop();
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          createTestWidget(
            const BarbellPlateCalculatorSheet(initialWeight: 120.0, unit: 'kg'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('btn_open_warmup_from_plate_calc')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BarbellWarmupCalculatorSheet), findsOneWidget);
        expect(find.text('120.0'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Ultra-short landscape viewport (800x360) renders sheet and WorkoutLoggerView without overflow',
      (tester) async {
        setupLandscape(tester);
        await tester.pumpWidget(
          createTestWidget(
            const BarbellWarmupCalculatorSheet(
              initialWeight: 100.0,
              initialReps: 5,
              unit: 'kg',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Barbell Warmup Auto-Calculator'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(createTestWidget(const WorkoutLoggerView()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
