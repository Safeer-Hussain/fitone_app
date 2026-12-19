import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';

import '../../../domain/entities/sleep_debt.dart';
import '../stores/dashboard_store.dart';
import 'sleep_debt_sheet.dart';

class SleepDebtCard extends StatelessWidget {
  final DashboardStore store;
  final bool isCompact;

  const SleepDebtCard({super.key, required this.store, this.isCompact = false});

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

  @override
  Widget build(BuildContext context) {
    return Observer(
      builder: (_) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final report = store.sleepDebtReport;
        final accent = _severityColor(report.severity, colorScheme);

        return Card(
          key: const ValueKey('card_biometric_sleep_debt'),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => SleepDebtSheet.show(context, store: store),
            child: Padding(
              padding: EdgeInsets.all(isCompact ? 12 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bedtime_outlined,
                              size: isCompact ? 14 : 16,
                              color: accent,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '14-DAY SLEEP DEBT',
                                style: TextStyle(
                                  fontSize: isCompact ? 10 : 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isCompact ? 6 : 8,
                          vertical: isCompact ? 2 : 3,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          report.severityLabel,
                          style: TextStyle(
                            color: accent,
                            fontSize: isCompact ? 9 : 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isCompact ? 8 : 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${report.cumulativeDebtHours.toStringAsFixed(1)}h',
                              key: const ValueKey('card_sleep_debt_value'),
                              style: TextStyle(
                                fontSize: isCompact ? 22 : 28,
                                fontWeight: FontWeight.w900,
                                color: accent,
                              ),
                            ),
                            Text(
                              'vs ${report.baselineHours.toStringAsFixed(1)}h/night target (Mean ${report.averageNightlyHours.toStringAsFixed(1)}h)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isCompact ? 10 : 11,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isCompact ? 8 : 10,
                          vertical: isCompact ? 4 : 6,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Calculator',
                          style: TextStyle(
                            fontSize: isCompact ? 10 : 11,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isCompact ? 8 : 12),
                  Divider(height: 1, color: colorScheme.outlineVariant),
                  SizedBox(height: isCompact ? 8 : 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniProjectionTile(
                          label: 'Cognitive Cap',
                          value:
                              '${report.cognitivePerformancePct.toStringAsFixed(0)}%',
                          color: colorScheme.secondary,
                          colorScheme: colorScheme,
                          isCompact: isCompact,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MiniProjectionTile(
                          label: 'Muscular Repair',
                          value:
                              '${report.muscularRecoveryPct.toStringAsFixed(0)}%',
                          color: colorScheme.primary,
                          colorScheme: colorScheme,
                          isCompact: isCompact,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MiniProjectionTile(
                          label: '7d Recovery',
                          value:
                              '+${report.recommendedCatchupMinutesPerNight}m/nt',
                          color: accent,
                          colorScheme: colorScheme,
                          isCompact: isCompact,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniProjectionTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final ColorScheme colorScheme;
  final bool isCompact;

  const _MiniProjectionTile({
    required this.label,
    required this.value,
    required this.color,
    required this.colorScheme,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 6 : 8,
        vertical: isCompact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isCompact ? 9 : 10,
              color: colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isCompact ? 11 : 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
