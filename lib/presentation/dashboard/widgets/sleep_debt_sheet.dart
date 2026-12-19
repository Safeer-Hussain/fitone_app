import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../domain/entities/sleep_debt.dart';
import '../stores/dashboard_store.dart';

class SleepDebtSheet extends StatelessWidget {
  final DashboardStore store;

  const SleepDebtSheet({super.key, required this.store});

  static void show(BuildContext context, {required DashboardStore store}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SleepDebtSheet(store: store),
    );
  }

  Color _severityColor(SleepDebtSeverity severity, ColorScheme colorScheme) {
    switch (severity) {
      case SleepDebtSeverity.optimal:
        return colorScheme.primary;
      case SleepDebtSeverity.mild:
        return colorScheme.secondary;
      case SleepDebtSeverity.moderate:
        return colorScheme.tertiary;
      case SleepDebtSeverity.severe:
        return colorScheme.error;
    }
  }

  Future<void> _showLogSleepDialog(
    BuildContext context, {
    NightlySleepLog? existingLog,
  }) async {
    final now = DateTime.now();
    final targetDateStr =
        existingLog?.dateStr ??
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final savedHours = await showDialog<double>(
      context: context,
      builder: (_) => _LogSleepDialog(
        targetDateStr: targetDateStr,
        initialHours: existingLog?.hoursSlept ?? 7.5,
        initialEfficiency: existingLog?.sleepEfficiencyPct ?? 90,
        store: store,
      ),
    );

    if (savedHours != null && context.mounted) {
      AppFeedback.showSuccess(
        context,
        'Logged ${savedHours.toStringAsFixed(1)}h sleep for $targetDateStr',
      );
    }
  }

  void _copyReport(BuildContext context, SleepDebtReport report) {
    Clipboard.setData(ClipboardData(text: report.summaryReportText));
    AppFeedback.showSuccess(
      context,
      '14-day sleep debt report copied to clipboard',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Observer(
      builder: (_) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final isLandscape =
            MediaQuery.of(context).orientation == Orientation.landscape;

        final report = store.sleepDebtReport;
        final baseline = store.sleepBaselineHours;
        final accent = _severityColor(report.severity, colorScheme);

        final leftPaneContent = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDebtHeroCard(report, accent, colorScheme),
            const SizedBox(height: 12),
            _buildBaselineSelectorCard(baseline, colorScheme),
            const SizedBox(height: 12),
            _buildRecoveryImpactCard(report, colorScheme),
          ],
        );

        final rightPaneContent = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFourteenDayBarChart(report, colorScheme, accent),
            const SizedBox(height: 12),
            _buildRecoveryProtocolCard(report, colorScheme),
            const SizedBox(height: 12),
            _buildRecentNightsList(context, report, colorScheme),
            const SizedBox(height: 14),
            _buildActionButtons(context, report, colorScheme),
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
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant),
                ),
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
                        Icon(Icons.bedtime_rounded, color: accent, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Biometric Sleep Debt Calculator',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '14-Day Rolling Deficit vs ${baseline.toStringAsFixed(1)}h Athlete Baseline',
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
                        IconButton(
                          key: const ValueKey('btn_open_log_sleep_dialog'),
                          onPressed: () => _showLogSleepDialog(context),
                          icon: Icon(
                            Icons.add_circle_outline_rounded,
                            color: colorScheme.primary,
                            size: 22,
                          ),
                          tooltip: 'Log Nightly Sleep',
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.close_rounded,
                            color: colorScheme.onSurfaceVariant,
                          ),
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
                                  child: leftPaneContent,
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
                                  child: rightPaneContent,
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
                                leftPaneContent,
                                const SizedBox(height: 12),
                                rightPaneContent,
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDebtHeroCard(
    SleepDebtReport report,
    Color accent,
    ColorScheme colorScheme,
  ) {
    final signBalance = report.netBalanceHours >= 0
        ? '+${report.netBalanceHours.toStringAsFixed(1)}h'
        : '${report.netBalanceHours.toStringAsFixed(1)}h';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Text(
            '14-DAY CUMULATIVE SLEEP DEBT',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${report.cumulativeDebtHours.toStringAsFixed(1)} hrs',
            key: const ValueKey('text_cumulative_sleep_debt'),
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w900,
              color: accent,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: accent.withValues(alpha: 0.4)),
                ),
                child: Text(
                  report.severityLabel,
                  key: const ValueKey('badge_sleep_debt_severity'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Avg ${report.averageNightlyHours.toStringAsFixed(1)}h/night • Balance $signBalance',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBaselineSelectorCard(double baseline, ColorScheme colorScheme) {
    const presets = [7.0, 7.5, 8.0, 8.5, 9.0];

    return Container(
      padding: const EdgeInsets.all(14),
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
                  'ATHLETE SLEEP BASELINE',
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
              Text(
                '${baseline.toStringAsFixed(1)} hrs / night',
                key: const ValueKey('text_sleep_baseline_value'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          Slider(
            key: const ValueKey('slider_sleep_baseline'),
            value: baseline.clamp(6.5, 9.5),
            min: 6.5,
            max: 9.5,
            divisions: 6,
            activeColor: colorScheme.primary,
            inactiveColor: colorScheme.surfaceContainerHighest,
            onChanged: store.setSleepBaselineHours,
          ),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: presets.map((p) {
              final selected = (baseline - p).abs() < 0.05;
              return ChoiceChip(
                key: ValueKey('chip_baseline_${p.toStringAsFixed(1)}'),
                label: Text('${p.toStringAsFixed(1)}h'),
                selected: selected,
                selectedColor: colorScheme.primary,
                labelStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? colorScheme.onPrimary
                      : colorScheme.onSurface,
                ),
                onSelected: (_) => store.setSleepBaselineHours(p),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildRecoveryImpactCard(
    SleepDebtReport report,
    ColorScheme colorScheme,
  ) {
    final cogPct = report.cognitivePerformancePct;
    final musPct = report.muscularRecoveryPct;

    return Container(
      padding: const EdgeInsets.all(14),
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
                  'COGNITIVE & MUSCULAR RECOVERY IMPACT',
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
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Readiness ${report.estimatedReadinessImpact} pts',
                  key: const ValueKey('text_readiness_sleep_penalty'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ImpactBarRow(
            title: 'Cognitive Vigilance & Focus',
            trailingLabel:
                '${cogPct.toStringAsFixed(0)}% (+${report.reactionLatencyDeltaMs}ms delay)',
            value: (cogPct / 100.0).clamp(0.0, 1.0),
            color: colorScheme.secondary,
            colorScheme: colorScheme,
            description: report.cognitiveImpactSummary,
          ),
          const Divider(height: 18),
          _ImpactBarRow(
            title: 'Muscular & Anabolic Repair',
            trailingLabel:
                '${musPct.toStringAsFixed(0)}% (-${report.anabolicSuppressionPct.toStringAsFixed(1)}% glycogen)',
            value: (musPct / 100.0).clamp(0.0, 1.0),
            color: colorScheme.primary,
            colorScheme: colorScheme,
            description: report.muscularImpactSummary,
          ),
        ],
      ),
    );
  }

  Widget _buildFourteenDayBarChart(
    SleepDebtReport report,
    ColorScheme colorScheme,
    Color accent,
  ) {
    final logs = report.nightlyLogs;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '14-DAY NIGHTLY SLEEP VS BASELINE',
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
              Text(
                '${report.deficitNightsCount} deficit / ${report.optimalNightsCount} met',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 135,
            child: logs.isEmpty
                ? Center(
                    child: Text(
                      'No sleep logs recorded yet.',
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  )
                : BarChart(
                    BarChartData(
                      minY: 0,
                      maxY: 11,
                      barTouchData: BarTouchData(enabled: false),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 2,
                        getDrawingHorizontalLine: (v) => FlLine(
                          color: colorScheme.outlineVariant,
                          strokeWidth: 0.7,
                        ),
                      ),
                      extraLinesData: ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(
                            y: report.baselineHours,
                            color: colorScheme.primary,
                            strokeWidth: 1.5,
                            dashArray: const [5, 4],
                          ),
                        ],
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: 4,
                            getTitlesWidget: (v, meta) => Text(
                              '${v.toInt()}h',
                              style: TextStyle(
                                fontSize: 10,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 20,
                            getTitlesWidget: (v, meta) {
                              final idx = v.toInt();
                              if (idx < 0 || idx >= logs.length) {
                                return const SizedBox.shrink();
                              }
                              if (idx == 0 ||
                                  idx == logs.length - 1 ||
                                  idx % 4 == 0) {
                                final parts = logs[idx].dateStr.split('-');
                                final label = parts.length == 3
                                    ? '${parts[1]}/${parts[2]}'
                                    : logs[idx].dateStr;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(logs.length, (i) {
                        final log = logs[i];
                        final metGoal =
                            log.hoursSlept >= report.baselineHours - 0.01;
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: log.hoursSlept.clamp(0.0, 11.0),
                              width: logs.length > 10 ? 10 : 16,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                              color: metGoal
                                  ? colorScheme.primary
                                  : (log.hoursSlept >=
                                            report.baselineHours - 1.0
                                        ? colorScheme.secondary
                                        : colorScheme.error),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecoveryProtocolCard(
    SleepDebtReport report,
    ColorScheme colorScheme,
  ) {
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
            Icons.auto_fix_high_rounded,
            size: 18,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '7-Night Recovery Payback Protocol',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  report.recoveryPlanSummary,
                  key: const ValueKey('text_sleep_recovery_protocol'),
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentNightsList(
    BuildContext context,
    SleepDebtReport report,
    ColorScheme colorScheme,
  ) {
    final reversed = report.nightlyLogs.reversed.take(5).toList();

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
                  'RECENT NIGHTS (TAP TO EDIT)',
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
              TextButton.icon(
                key: const ValueKey('btn_inline_log_sleep'),
                onPressed: () => _showLogSleepDialog(context),
                icon: const Icon(Icons.edit_calendar_rounded, size: 14),
                label: const Text('Log Night', style: TextStyle(fontSize: 11)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...reversed.map((log) {
            final delta = log.deltaFromBaseline(report.baselineHours);
            final isSurplus = delta >= 0;
            final deltaText = isSurplus
                ? '+${delta.toStringAsFixed(1)}h'
                : '${delta.toStringAsFixed(1)}h';

            return InkWell(
              key: ValueKey('sleep_night_row_${log.dateStr}'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => _showLogSleepDialog(context, existingLog: log),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Row(
                  children: [
                    Text(
                      log.dateStr,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${log.hoursSlept.toStringAsFixed(1)}h (${log.sleepEfficiencyPct}%)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (isSurplus
                                    ? colorScheme.primary
                                    : colorScheme.error)
                                .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        deltaText,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: isSurplus
                              ? colorScheme.primary
                              : colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    SleepDebtReport report,
    ColorScheme colorScheme,
  ) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const ValueKey('btn_reset_sleep_window'),
            onPressed: () async {
              await store.resetSleepLogsToDefault();
              if (context.mounted) {
                AppFeedback.showInfo(
                  context,
                  'Reset 14-day sleep window to telemetry baseline',
                );
              }
            },
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text(
              'Reset 14d',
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
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: ElevatedButton.icon(
            key: const ValueKey('btn_copy_sleep_debt_report'),
            onPressed: () => _copyReport(context, report),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text(
              'Copy Sleep Debt Report',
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
    );
  }
}

class _ImpactBarRow extends StatelessWidget {
  final String title;
  final String trailingLabel;
  final double value;
  final Color color;
  final ColorScheme colorScheme;
  final String description;

  const _ImpactBarRow({
    required this.title,
    required this.trailingLabel,
    required this.value,
    required this.color,
    required this.colorScheme,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              trailingLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 7,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          description,
          style: TextStyle(
            fontSize: 11,
            color: colorScheme.onSurfaceVariant,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

class _LogSleepDialog extends StatefulWidget {
  final String targetDateStr;
  final double initialHours;
  final int initialEfficiency;
  final DashboardStore store;

  const _LogSleepDialog({
    required this.targetDateStr,
    required this.initialHours,
    required this.initialEfficiency,
    required this.store,
  });

  @override
  State<_LogSleepDialog> createState() => _LogSleepDialogState();
}

class _LogSleepDialogState extends State<_LogSleepDialog> {
  late final TextEditingController _hoursController;
  late final TextEditingController _efficiencyController;
  String? _hoursError;
  String? _effError;

  @override
  void initState() {
    super.initState();
    _hoursController = TextEditingController(
      text: widget.initialHours.toStringAsFixed(1),
    );
    _efficiencyController = TextEditingController(
      text: widget.initialEfficiency.toString(),
    );
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _efficiencyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final parsedHours = double.tryParse(_hoursController.text.trim());
    final parsedEff = int.tryParse(_efficiencyController.text.trim());

    String? hErr;
    String? eErr;
    if (parsedHours == null || parsedHours <= 0 || parsedHours > 16.0) {
      hErr = 'Enter sleep duration between 0.5 and 16.0 hrs.';
    }
    if (parsedEff == null || parsedEff < 40 || parsedEff > 100) {
      eErr = 'Enter efficiency between 40 and 100%.';
    }

    if (hErr != null || eErr != null) {
      setState(() {
        _hoursError = hErr;
        _effError = eErr;
      });
      return;
    }

    await widget.store.logNightlySleep(
      dateStr: widget.targetDateStr,
      hoursSlept: parsedHours!,
      sleepEfficiencyPct: parsedEff!,
    );
    if (mounted) {
      Navigator.of(context).pop(parsedHours);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      backgroundColor: theme.scaffoldBackgroundColor,
      title: Text(
        'Log Nightly Sleep (${widget.targetDateStr})',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('field_sleep_hours_input'),
              controller: _hoursController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Sleep Duration (hours)',
                suffixText: 'hrs',
                errorText: _hoursError,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('field_sleep_efficiency_input'),
              controller: _efficiencyController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Sleep Efficiency (%)',
                suffixText: '%',
                errorText: _effError,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ),
        ElevatedButton(
          key: const ValueKey('btn_save_sleep_log'),
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
          ),
          child: const Text('Save Night'),
        ),
      ],
    );
  }
}
