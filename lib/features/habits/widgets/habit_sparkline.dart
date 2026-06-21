import 'package:flutter/material.dart';

class HabitSparkline extends StatelessWidget {
  final Set<DateTime> completedDates;
  final Color color;
  final int days;

  static const _dotSize = 6.0;
  static const _dotGap = 2.0;

  const HabitSparkline({
    super.key,
    required this.completedDates,
    required this.color,
    this.days = 7,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(days, (i) {
        final date = todayDate.subtract(Duration(days: days - 1 - i));
        final isCompleted = completedDates.contains(date);
        return Container(
          width: _dotSize,
          height: _dotSize,
          margin: EdgeInsets.only(right: i < days - 1 ? _dotGap : 0),
          decoration: BoxDecoration(
            color: isCompleted
                ? color.withValues(alpha: 0.7)
                : colorScheme.onSurfaceVariant.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }
}
