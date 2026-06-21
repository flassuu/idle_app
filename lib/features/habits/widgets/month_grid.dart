import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/habit_providers.dart';

class MonthGrid extends ConsumerWidget {
  final String habitId;
  final Set<DateTime> completedDates;
  final Color color;
  final DateTime now;
  final DateTime? viewMonth;

  const MonthGrid({
    super.key,
    required this.habitId,
    required this.completedDates,
    required this.color,
    required this.now,
    this.viewMonth,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final month = viewMonth ?? now;
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final lastOfMonth = DateTime(month.year, month.month + 1, 0);
    final startWeekday = firstOfMonth.weekday; // 1=Mon..7=Sun
    final daysInMonth = lastOfMonth.day;

    final dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Column(
      children: [
        // Day headers
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: dayLabels
              .map((l) => SizedBox(
                    width: 28,
                    child: Text(l,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 10,
                            color: colorScheme.onSurfaceVariant))),
              )
              .toList(),
        ),
        const SizedBox(height: 4),
        // Calendar grid
        ...List.generate(_weeks(daysInMonth, startWeekday), (wi) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(7, (di) {
                final dayNum = wi * 7 + di - (startWeekday - 1) + 1;
                if (dayNum < 1 || dayNum > daysInMonth) {
                  return const SizedBox(width: 28, height: 28);
                }
                final date = DateTime(month.year, month.month, dayNum);
                final isCompleted = completedDates.contains(date);
                final isPast = date.isBefore(now) || date == now;
                final isFuture = date.isAfter(now);

                return GestureDetector(
                  onTap: isPast
                      ? () => ref
                          .read(habitActionsProvider)
                          .toggleDate(habitId, date)
                      : null,
                  child: Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? color.withValues(alpha: 0.5)
                          : null,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '$dayNum',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: isFuture
                            ? colorScheme.onSurface.withValues(alpha: 0.25)
                            : isCompleted
                                ? colorScheme.onSurface
                                : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ],
    );
  }

  int _weeks(int days, int startWeekday) {
    return ((days + startWeekday - 1) / 7).ceil();
  }
}
