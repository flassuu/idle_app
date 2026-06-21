import 'package:flutter/material.dart';

class FontChoice {
  final String label;
  final String family;
  const FontChoice(this.label, this.family);
}

const fontChoices = [
  FontChoice('System', 'sans-serif'),
  FontChoice('Serif', 'serif'),
  FontChoice('Monospace', 'monospace'),
  FontChoice('Light', 'sans-serif-light'),
  FontChoice('Condensed', 'sans-serif-condensed'),
];

class FontSettings {
  final String heading1;
  final String heading2;
  final String body;

  const FontSettings({
    this.heading1 = 'sans-serif',
    this.heading2 = 'sans-serif',
    this.body = 'sans-serif',
  });

  FontSettings copyWith({String? heading1, String? heading2, String? body}) {
    return FontSettings(
      heading1: heading1 ?? this.heading1,
      heading2: heading2 ?? this.heading2,
      body: body ?? this.body,
    );
  }

  static FontSettings fromIndexes(int h1, int h2, int b) {
    return FontSettings(
      heading1: fontChoices[h1].family,
      heading2: fontChoices[h2].family,
      body: fontChoices[b].family,
    );
  }
}

enum DashboardSection {
  tasks('checklist', Icons.checklist),
  habits('habits', Icons.repeat),
  pomodoro('pomodoro', Icons.timer_outlined),
  badHabits('bad_habits', Icons.block),
  statistics('statistics', Icons.bar_chart);

  final String id;
  final IconData icon;
  const DashboardSection(this.id, this.icon);
}

enum WeekStart { monday, sunday }

enum HabitViewMode { row, tile }

class TileConfig {
  final int? color;
  final double height;
  final bool autoHeight;
  final double scale;
  final HabitViewMode habitViewMode;

  const TileConfig({
    this.color,
    this.height = 400,
    this.autoHeight = true,
    this.scale = 1.0,
    this.habitViewMode = HabitViewMode.row,
  });

  Map<String, dynamic> toJson() => {
        if (color != null) 'color': color,
        'height': height,
        'autoHeight': autoHeight,
        'scale': scale,
        'habitViewMode': habitViewMode.index,
      };

  factory TileConfig.fromJson(Map<String, dynamic> json) => TileConfig(
        color: json['color'] as int?,
        height: (json['height'] as num?)?.toDouble() ?? 400,
        autoHeight: (json['autoHeight'] as bool?) ?? true,
        scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
        habitViewMode: json['habitViewMode'] != null
            ? HabitViewMode.values[json['habitViewMode'] as int]
            : HabitViewMode.row,
      );
}
