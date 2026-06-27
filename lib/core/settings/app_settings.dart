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

enum WeekStart {
  monday(DateTime.monday),
  sunday(DateTime.sunday),
  tuesday(DateTime.tuesday),
  wednesday(DateTime.wednesday),
  thursday(DateTime.thursday),
  friday(DateTime.friday),
  saturday(DateTime.saturday);

  final int weekday;
  const WeekStart(this.weekday);

  String get label {
    const names = ['Monday', 'Sunday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
    return names[index];
  }

  bool get isMonday => this == WeekStart.monday;
  bool get isSunday => this == WeekStart.sunday;
}

enum NavItemId {
  tasks('tasks', 'Tasks', Icons.checklist_rounded),
  home('home', 'Home', Icons.grid_view_rounded),
  habits('habits', 'Habits', Icons.self_improvement_rounded),
  projects('projects', 'Projects', Icons.folder_rounded),
  pomodoro('pomodoro', 'Pomodoro', Icons.timer_rounded),
  addictions('addictions', 'Addictions', Icons.block_rounded),
  stats('stats', 'Stats', Icons.bar_chart_rounded),
  settings('settings', 'Settings', Icons.settings_rounded);

  final String id;
  final String label;
  final IconData icon;

  const NavItemId(this.id, this.label, this.icon);

  static NavItemId fromId(String id) {
    if (id == 'bad_habits' || id == 'addictions') return NavItemId.addictions;
    return NavItemId.values.firstWhere((e) => e.id == id, orElse: () => NavItemId.settings);
  }
  static const defaultToolbar = [NavItemId.tasks, NavItemId.home, NavItemId.habits];
  static const defaultFab = [
    NavItemId.projects,
    NavItemId.pomodoro,
    NavItemId.addictions,
    NavItemId.stats,
    NavItemId.settings,
  ];
}

class TileConfig {
  final int? color;
  final double? height;

  const TileConfig({
    this.color,
    this.height,
  });

  Map<String, dynamic> toJson() => {
        if (color != null) 'color': color,
        if (height != null) 'height': height,
      };

  factory TileConfig.fromJson(Map<String, dynamic> json) => TileConfig(
        color: json['color'] as int?,
        height: (json['height'] as num?)?.toDouble(),
      );
}
