import 'package:flutter/material.dart';

class WeekRow extends StatelessWidget {
  final Set<DateTime> completedDates;
  final Color color;
  final DateTime now;

  const WeekRow({
    super.key,
    required this.completedDates,
    required this.color,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final weekday = now.weekday; // 1=Mon..7=Sun
    final monday = now.subtract(Duration(days: weekday - 1));

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(7, (i) {
        final day = monday.add(Duration(days: i));
        final isCompleted = completedDates.contains(day);
        final isPast = day.isBefore(now) || day == now;
        final isToday = day == now;

        return Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isCompleted
                ? color.withValues(alpha: 0.5)
                : isToday
                    ? colorScheme.primaryContainer.withValues(alpha: 0.4)
                    : null,
            borderRadius: BorderRadius.circular(6),
            border: isToday
                ? Border.all(color: colorScheme.primary, width: 1.5)
                : null,
          ),
          child: Text(
            '${day.day}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
              color: isPast
                  ? colorScheme.onSurface
                  : colorScheme.onSurface.withValues(alpha: 0.35),
            ),
          ),
        );
      }),
    );
  }
}
