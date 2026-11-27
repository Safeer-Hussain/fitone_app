import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../domain/entities/barbell_plate.dart';
import '../../../domain/entities/barbell_warmup.dart';
import 'barbell_plate_calculator_sheet.dart';

class BarbellWarmupCalculatorSheet extends StatefulWidget {
  final double initialWeight;
  final int initialReps;
  final String unit;
  final ValueChanged<BarbellWarmupPlan>? onApplyWarmupPlan;

  const BarbellWarmupCalculatorSheet({
    super.key,
    this.initialWeight = 100.0,
    this.initialReps = 5,
    this.unit = 'kg',
    this.onApplyWarmupPlan,
  });

  static void show(
    BuildContext context, {
    double initialWeight = 100.0,
    int initialReps = 5,
    String unit = 'kg',
    ValueChanged<BarbellWarmupPlan>? onApplyWarmupPlan,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BarbellWarmupCalculatorSheet(
        initialWeight: initialWeight,
        initialReps: initialReps,
        unit: unit,
        onApplyWarmupPlan: onApplyWarmupPlan,
      ),
    );
  }

  @override
  State<BarbellWarmupCalculatorSheet> createState() =>
      _BarbellWarmupCalculatorSheetState();
}

class _BarbellWarmupCalculatorSheetState
    extends State<BarbellWarmupCalculatorSheet> {
  late BarbellUnit _unit;
  late double _targetWeight;
  late int _workingReps;
  late double _barWeight;

  @override
  void initState() {
    super.initState();
    _unit = widget.unit.toLowerCase() == 'lbs'
        ? BarbellUnit.lbs
        : BarbellUnit.kg;
    _targetWeight = widget.initialWeight > 0
        ? widget.initialWeight
        : (_unit == BarbellUnit.kg ? 100.0 : 225.0);
    _workingReps = widget.initialReps.clamp(1, 30);
    _barWeight = _unit == BarbellUnit.kg
        ? BarbellPlateCalculator.defaultBarWeightKg
        : BarbellPlateCalculator.defaultBarWeightLbs;
  }

  void _toggleUnit() {
    setState(() {
      if (_unit == BarbellUnit.kg) {
        _unit = BarbellUnit.lbs;
        _targetWeight = (_targetWeight * 2.20462).roundToDouble();
        _barWeight = BarbellPlateCalculator.defaultBarWeightLbs;
      } else {
        _unit = BarbellUnit.kg;
        _targetWeight = (_targetWeight / 2.20462).roundToDouble();
        _barWeight = BarbellPlateCalculator.defaultBarWeightKg;
      }
    });
  }

  void _adjustWeight(double delta) {
    setState(() {
      _targetWeight = double.parse((_targetWeight + delta).toStringAsFixed(2));
      if (_targetWeight < 0) _targetWeight = 0.0;
    });
  }

  void _setTargetWeight(double weight) {
    setState(() {
      _targetWeight = weight;
    });
  }

  void _setBarWeight(double weight) {
    setState(() {
      _barWeight = weight;
    });
  }

  void _setWorkingReps(int reps) {
    setState(() {
      _workingReps = reps.clamp(1, 30);
    });
  }

  void _showCustomWeightDialog() {
    final controller = TextEditingController(
      text: _targetWeight.toStringAsFixed(1),
    );
    String? errorMsg;

    showDialog(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final colorScheme = theme.colorScheme;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: theme.scaffoldBackgroundColor,
              title: Text(
                'Working Set Weight (${_unit == BarbellUnit.kg ? 'KG' : 'LBS'})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              content: TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                autofocus: true,
                decoration: InputDecoration(
                  suffixText: _unit == BarbellUnit.kg ? 'kg' : 'lbs',
                  errorText: errorMsg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final parsed = double.tryParse(controller.text.trim());
                    if (parsed == null || parsed <= 0) {
                      setDialogState(() {
                        errorMsg = 'Enter a positive working weight.';
                      });
                      return;
                    }
                    setState(() => _targetWeight = parsed);
                    Navigator.of(dialogContext).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                  ),
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _copyPlan(BarbellWarmupPlan plan) {
    Clipboard.setData(ClipboardData(text: plan.summaryDescription));
    AppFeedback.showSuccess(context, 'Warmup progression copied to clipboard');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    final plan = BarbellWarmupCalculator.calculate(
      targetWeight: _targetWeight,
      workingReps: _workingReps,
      barWeight: _barWeight,
      unit: _unit,
    );
    final unitStr = plan.unitLabel;

    final controlsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildWorkingTargetHero(plan, colorScheme, unitStr),
        const SizedBox(height: 12),
        _buildRepGoalSelector(plan, colorScheme),
        const SizedBox(height: 12),
        _buildQuickWeightSteps(colorScheme),
        const SizedBox(height: 12),
        _buildBarWeightSelector(colorScheme, unitStr),
        const SizedBox(height: 12),
        _buildWeightPresets(colorScheme, unitStr),
      ],
    );

    final scheduleColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRampSummaryStrip(plan, colorScheme, unitStr),
        const SizedBox(height: 12),
        Text(
          'AUTO-GENERATED RAMP-UP SEQUENCE',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        ...plan.warmupSets.map(
          (s) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _WarmupSetCard(
              warmupSet: s,
              unitStr: unitStr,
              colorScheme: colorScheme,
              onInspectPlates: () => BarbellPlateCalculatorSheet.show(
                context,
                initialWeight: s.weight,
                unit: unitStr,
              ),
            ),
          ),
        ),
        _buildWorkingSetPreviewCard(plan, colorScheme, unitStr),
        const SizedBox(height: 12),
        _buildGuidanceCard(plan, colorScheme),
        const SizedBox(height: 16),
        _buildActionButtons(plan, colorScheme),
        const SizedBox(height: 8),
      ],
    );

    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: SafeArea(
        child: Container(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.of(context).size.height *
                (isLandscape ? 0.96 : 0.90),
          ),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      color: colorScheme.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Barbell Warmup Auto-Calculator',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Bar x 10 -> 40% x 5 -> 60% x 3 -> 75% x 2 -> 85% x 1',
                            style: TextStyle(
                              fontSize: 11,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      key: const ValueKey('btn_warmup_unit_toggle'),
                      onPressed: _toggleUnit,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        side: BorderSide(color: colorScheme.primary),
                      ),
                      child: Text(
                        _unit == BarbellUnit.kg ? 'KG' : 'LBS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Close',
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: colorScheme.outlineVariant),
              Expanded(
                child: isLandscape
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: SingleChildScrollView(
                              physics: const ClampingScrollPhysics(),
                              padding: const EdgeInsets.all(14),
                              child: controlsColumn,
                            ),
                          ),
                          VerticalDivider(
                            width: 1,
                            color: colorScheme.outlineVariant,
                          ),
                          Expanded(
                            flex: 6,
                            child: SingleChildScrollView(
                              physics: const ClampingScrollPhysics(),
                              padding: const EdgeInsets.all(14),
                              child: scheduleColumn,
                            ),
                          ),
                        ],
                      )
                    : SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            controlsColumn,
                            const SizedBox(height: 16),
                            scheduleColumn,
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWorkingTargetHero(
    BarbellWarmupPlan plan,
    ColorScheme colorScheme,
    String unitStr,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TARGET WORKING SET',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(
                      _targetWeight.toStringAsFixed(1),
                      key: const ValueKey('warmup_target_weight_text'),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      '${unitStr.toUpperCase()} x ${plan.workingReps} reps',
                      key: const ValueKey('warmup_target_summary_text'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            key: const ValueKey('btn_edit_warmup_weight'),
            onPressed: _showCustomWeightDialog,
            icon: const Icon(Icons.edit_outlined, size: 20),
            tooltip: 'Type Exact Working Weight',
          ),
        ],
      ),
    );
  }

  Widget _buildRepGoalSelector(
    BarbellWarmupPlan plan,
    ColorScheme colorScheme,
  ) {
    const quickReps = [1, 3, 5, 8, 10, 12];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'TARGET REP GOAL: $_workingReps REPS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  plan.focusLabel,
                  key: const ValueKey('badge_warmup_focus_label'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
          Slider(
            key: const ValueKey('slider_warmup_working_reps'),
            value: _workingReps.toDouble().clamp(1.0, 20.0),
            min: 1.0,
            max: 20.0,
            divisions: 19,
            activeColor: colorScheme.secondary,
            inactiveColor: colorScheme.surfaceContainerHighest,
            onChanged: (v) => _setWorkingReps(v.round()),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: quickReps.map((r) {
              final selected = _workingReps == r;
              return ChoiceChip(
                key: ValueKey('chip_warmup_reps_$r'),
                label: Text('$r reps'),
                selected: selected,
                selectedColor: colorScheme.secondary,
                labelStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? colorScheme.onSecondary
                      : colorScheme.onSurface,
                ),
                onSelected: (_) => _setWorkingReps(r),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickWeightSteps(ColorScheme colorScheme) {
    final steps = _unit == BarbellUnit.kg
        ? [-20.0, -10.0, -5.0, -2.5, 2.5, 5.0, 10.0, 20.0]
        : [-45.0, -25.0, -10.0, -5.0, 5.0, 10.0, 25.0, 45.0];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'WORKING LOAD ADJUSTMENTS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: steps.map((s) {
              final isPositive = s > 0;
              final label =
                  '${isPositive ? '+' : ''}${s.toStringAsFixed(s.truncateToDouble() == s ? 0 : 1)}';
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ActionChip(
                  label: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isPositive
                          ? colorScheme.primary
                          : colorScheme.error,
                    ),
                  ),
                  side: BorderSide(
                    color: isPositive
                        ? colorScheme.primary.withValues(alpha: 0.4)
                        : colorScheme.error.withValues(alpha: 0.4),
                  ),
                  onPressed: () => _adjustWeight(s),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildBarWeightSelector(ColorScheme colorScheme, String unitStr) {
    final bars = _unit == BarbellUnit.kg
        ? [20.0, 15.0, 10.0]
        : [45.0, 35.0, 25.0];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'BARBELL SPECIFICATION',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: bars.map((b) {
              final isSelected = (_barWeight - b).abs() < 0.1;
              final label = _unit == BarbellUnit.kg
                  ? (b == 20.0
                        ? '20kg Olympic'
                        : (b == 15.0 ? '15kg Women\'s' : '10kg Technique'))
                  : (b == 45.0
                        ? '45lb Olympic'
                        : (b == 35.0 ? '35lb Women\'s' : '25lb Technique'));

              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  key: ValueKey('chip_bar_spec_${b.toInt()}'),
                  label: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: isSelected
                          ? colorScheme.onPrimary
                          : colorScheme.onSurface,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: colorScheme.primary,
                  onSelected: (_) => _setBarWeight(b),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildWeightPresets(ColorScheme colorScheme, String unitStr) {
    final presets = _unit == BarbellUnit.kg
        ? [60.0, 80.0, 100.0, 120.0, 140.0, 180.0]
        : [135.0, 185.0, 225.0, 275.0, 315.0, 405.0];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'WORKING LOAD PRESETS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: presets.map((p) {
              final isSelected = (_targetWeight - p).abs() < 0.1;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  key: ValueKey('chip_warmup_preset_${p.toInt()}'),
                  label: Text(
                    '${p.toInt()} $unitStr',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: isSelected
                          ? colorScheme.onPrimary
                          : colorScheme.onSurface,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: colorScheme.primary,
                  onSelected: (_) => _setTargetWeight(p),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildRampSummaryStrip(
    BarbellWarmupPlan plan,
    ColorScheme colorScheme,
    String unitStr,
  ) {
    final mins = (plan.totalRestSeconds / 60).toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryStat(
              label: 'Warmup Sets',
              value: '${plan.warmupSets.length}',
              colorScheme: colorScheme,
            ),
          ),
          Container(width: 1, height: 26, color: colorScheme.outlineVariant),
          Expanded(
            child: _SummaryStat(
              label: 'Warmup Vol',
              value: '${plan.totalWarmupVolume.toStringAsFixed(0)} $unitStr',
              colorScheme: colorScheme,
            ),
          ),
          Container(width: 1, height: 26, color: colorScheme.outlineVariant),
          Expanded(
            child: _SummaryStat(
              label: 'Est. Time',
              value: '$mins min',
              colorScheme: colorScheme,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkingSetPreviewCard(
    BarbellWarmupPlan plan,
    ColorScheme colorScheme,
    String unitStr,
  ) {
    final res = plan.workingSetPlateResult;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '100%',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Target Working Set: ${plan.workingWeight.toStringAsFixed(1)} $unitStr x ${plan.workingReps} reps',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.fitness_center_rounded,
                  size: 18,
                  color: colorScheme.primary,
                ),
                tooltip: 'Inspect Target Sleeve',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                onPressed: () => BarbellPlateCalculatorSheet.show(
                  context,
                  initialWeight: plan.workingWeight,
                  unit: unitStr,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _PlatePillsWrap(
            result: res,
            unitStr: unitStr,
            colorScheme: colorScheme,
          ),
        ],
      ),
    );
  }

  Widget _buildGuidanceCard(BarbellWarmupPlan plan, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: colorScheme.secondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CNS & Joint Readiness Protocol',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  plan.readinessGuidance,
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BarbellWarmupPlan plan, ColorScheme colorScheme) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const ValueKey('btn_copy_warmup_plan'),
            onPressed: () => _copyPlan(plan),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text(
              'Copy Plan',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: BorderSide(color: colorScheme.outlineVariant),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        if (widget.onApplyWarmupPlan != null) ...[
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              key: const ValueKey('btn_apply_warmup_plan'),
              onPressed: () {
                widget.onApplyWarmupPlan!(plan);
                Navigator.of(context).pop();
                AppFeedback.showSuccess(
                  context,
                  'Added ${plan.warmupSets.length} warmup sets to active session',
                );
              },
              icon: const Icon(Icons.playlist_add_rounded, size: 18),
              label: const Text(
                'Add to Session',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _WarmupSetCard extends StatelessWidget {
  final BarbellWarmupSet warmupSet;
  final String unitStr;
  final ColorScheme colorScheme;
  final VoidCallback onInspectPlates;

  const _WarmupSetCard({
    required this.warmupSet,
    required this.unitStr,
    required this.colorScheme,
    required this.onInspectPlates,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('warmup_set_card_${warmupSet.setNumber}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'W${warmupSet.setNumber} • ${warmupSet.percentageDisplay}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${warmupSet.weight.toStringAsFixed(1)} $unitStr x ${warmupSet.reps} reps',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${warmupSet.recommendedRestSeconds}s rest',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                key: ValueKey('btn_inspect_plates_w${warmupSet.setNumber}'),
                onPressed: onInspectPlates,
                icon: Icon(
                  Icons.view_column_rounded,
                  size: 18,
                  color: colorScheme.secondary,
                ),
                tooltip: 'Inspect Barbell Sleeve',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _PlatePillsWrap(
            result: warmupSet.plateResult,
            unitStr: unitStr,
            colorScheme: colorScheme,
          ),
        ],
      ),
    );
  }
}

class _PlatePillsWrap extends StatelessWidget {
  final BarbellPlateResult result;
  final String unitStr;
  final ColorScheme colorScheme;

  const _PlatePillsWrap({
    required this.result,
    required this.unitStr,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    if (result.platesPerSide.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          'Empty Barbell (${result.barWeight.toStringAsFixed(1)} $unitStr)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ...result.platesPerSide.map((lp) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: lp.plate.color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: lp.plate.color),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: lp.plate.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  '${lp.plate.label}$unitStr x ${lp.count}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          );
        }),
        Text(
          'per side',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final ColorScheme colorScheme;

  const _SummaryStat({
    required this.label,
    required this.value,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: colorScheme.onSurface,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
