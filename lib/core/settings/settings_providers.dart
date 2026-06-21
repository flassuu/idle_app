import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_settings.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

final amoledModeProvider = StateProvider<bool>((ref) => false);

final fontSettingsProvider =
    StateNotifierProvider<FontSettingsNotifier, FontSettings>((ref) {
  return FontSettingsNotifier();
});

class FontSettingsNotifier extends StateNotifier<FontSettings> {
  FontSettingsNotifier() : super(const FontSettings());

  void setHeading1(int index) =>
      state = FontSettings.fromIndexes(index, _indexOf(state.heading2), _indexOf(state.body));
  void setHeading2(int index) =>
      state = FontSettings.fromIndexes(_indexOf(state.heading1), index, _indexOf(state.body));
  void setBody(int index) =>
      state = FontSettings.fromIndexes(_indexOf(state.heading1), _indexOf(state.heading2), index);

  int _indexOf(String family) {
    return fontChoices.indexWhere((f) => f.family == family).clamp(0, fontChoices.length - 1);
  }
}

final localeProvider = StateProvider<Locale?>((ref) => null);

final developerModeProvider = StateProvider<bool>((ref) => false);

final weekStartProvider = StateProvider<WeekStart>((ref) => WeekStart.monday);

final dashboardSectionsProvider =
    StateNotifierProvider<DashboardSectionsNotifier, List<DashboardSection>>((ref) {
  return DashboardSectionsNotifier();
});

class DashboardSectionsNotifier extends StateNotifier<List<DashboardSection>> {
  DashboardSectionsNotifier() : super(DashboardSection.values.toList());

  void reorder(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex--;
    final item = state.removeAt(oldIndex);
    state.insert(newIndex, item);
  }

  void remove(DashboardSection section) {
    state = state.where((s) => s != section).toList();
  }

  void add(DashboardSection section) {
    if (!state.contains(section)) {
      state = [...state, section];
    }
  }

  List<DashboardSection> get available =>
      DashboardSection.values.where((s) => !state.contains(s)).toList();
}
