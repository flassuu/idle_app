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
  habits('self_improvement', Icons.self_improvement),
  settings('settings', Icons.settings);

  final String id;
  final IconData icon;
  const DashboardSection(this.id, this.icon);
}
