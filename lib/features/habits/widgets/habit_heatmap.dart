import 'package:flutter/material.dart';

class HabitHeatmap extends StatelessWidget {
  final Set<DateTime> completedDates;
  final Color habitColor;
  final int months;
  final DateTime? now;

  static const _cellSize = 14.0;
  static const _cellGap = 3.0;
  static const _dayLabelWidth = 24.0;
  static const _monthLabelHeight = 20.0;
  static const _startOnMonday = true;

  const HabitHeatmap({
    super.key,
    required this.completedDates,
    required this.habitColor,
    this.months = 12,
    this.now,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final today = now ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final startDate = todayDate.subtract(Duration(days: 365 * months ~/ 12));

    final days = <DateTime>[];
    var d = startDate;
    while (d.isBefore(todayDate) || d == todayDate) {
      days.add(d);
      d = d.add(const Duration(days: 1));
    }

    final weeks = <List<DateTime?>>[];
    List<DateTime?> currentWeek = List.filled(7, null);
    for (final day in days) {
      final weekday = _weekdayIndex(day.weekday);
      currentWeek[weekday] = day;
      if (weekday == 6) {
        weeks.add(currentWeek);
        currentWeek = List.filled(7, null);
      }
    }
    if (currentWeek.any((d) => d != null)) {
      weeks.add(currentWeek);
    }

    final monthLabels = <String>[];
    var lastMonth = -1;
    for (final week in weeks) {
      final firstDay = week.firstWhere((d) => d != null);
      if (firstDay != null && firstDay.month != lastMonth) {
        final monthName = _monthAbbr(firstDay.month);
        monthLabels.add(monthName);
        lastMonth = firstDay.month;
      } else {
        monthLabels.add('');
      }
    }

    return SizedBox(
      height: 7 * (_cellSize + _cellGap) + _monthLabelHeight + 8,
      child: Stack(
        children: [
          Positioned(
            left: _dayLabelWidth,
            top: _monthLabelHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(weeks.length, (wi) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(7, (di) {
                    final day = weeks[wi][di];
                    final isCompleted = day != null && completedDates.contains(day);

                    return Container(
                      width: _cellSize,
                      height: _cellSize,
                      margin: EdgeInsets.only(
                        right: wi < weeks.length - 1 ? _cellGap : 0,
                        bottom: _cellGap,
                      ),
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? habitColor.withValues(alpha: 0.7)
                            : colorScheme.onSurfaceVariant.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    );
                  }),
                );
              }),
            ),
          ),
          Positioned(
            left: _dayLabelWidth,
            top: 0,
            child: Row(
              children: List.generate(weeks.length, (wi) {
                return SizedBox(
                  width: _cellSize + (wi < weeks.length - 1 ? _cellGap : 0),
                  child: Text(
                    monthLabels[wi],
                    style: TextStyle(
                      fontSize: 9,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              }),
            ),
          ),
          Positioned(
            left: 0,
            top: _monthLabelHeight + _cellSize + _cellGap,
            child: Column(
              children: [0, 2, 4]
                  .map((di) => SizedBox(
                        height: _cellSize + _cellGap,
                        child: Text(
                          _dayAbbr(di),
                          style: TextStyle(
                            fontSize: 9,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  int _weekdayIndex(int weekday) {
    if (_startOnMonday) {
      return weekday - 1;
    }
    return weekday % 7;
  }

  String _monthAbbr(int month) {
    return [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ][month];
  }

  String _dayAbbr(int weekdayIndex) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[weekdayIndex];
  }
}
