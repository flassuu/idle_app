import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_settings.dart';
import 'settings_service.dart';

final themeModeProvider =
    StateProvider<ThemeMode>((ref) => SettingsService.getThemeMode());

final amoledModeProvider =
    StateProvider<bool>((ref) => SettingsService.getAmoledMode());

final fontSettingsProvider =
    StateNotifierProvider<FontSettingsNotifier, FontSettings>((ref) {
  return FontSettingsNotifier();
});

class FontSettingsNotifier extends StateNotifier<FontSettings> {
  FontSettingsNotifier() : super(SettingsService.getFontSettings());

  void setHeading1(int index) {
    state = FontSettings.fromIndexes(
        index, _indexOf(state.heading2), _indexOf(state.body));
    SettingsService.setFontSettings(state);
  }

  void setHeading2(int index) {
    state = FontSettings.fromIndexes(
        _indexOf(state.heading1), index, _indexOf(state.body));
    SettingsService.setFontSettings(state);
  }

  void setBody(int index) {
    state = FontSettings.fromIndexes(
        _indexOf(state.heading1), _indexOf(state.heading2), index);
    SettingsService.setFontSettings(state);
  }

  int _indexOf(String family) {
    return fontChoices
        .indexWhere((f) => f.family == family)
        .clamp(0, fontChoices.length - 1);
  }
}

final localeProvider =
    StateProvider<Locale?>((ref) => SettingsService.getLocale());

final developerModeProvider =
    StateProvider<bool>((ref) => SettingsService.getDeveloperMode());

final weekStartProvider =
    StateProvider<WeekStart>((ref) => SettingsService.getWeekStart());

final seedColorProvider =
    StateProvider<Color?>((ref) => SettingsService.getSeedColor());

final navToolbarProvider =
    StateProvider<List<NavItemId>>((ref) => SettingsService.getNavToolbar());

final navFabProvider =
    StateProvider<List<NavItemId>>((ref) => SettingsService.getNavFab());

final dashboardSectionsProvider =
    StateNotifierProvider<DashboardSectionsNotifier, List<DashboardSection>>(
        (ref) {
  return DashboardSectionsNotifier();
});

final tileConfigProvider = StateNotifierProvider<TileConfigNotifier,
    Map<DashboardSection, TileConfig>>((ref) {
  return TileConfigNotifier();
});

class TileConfigNotifier
    extends StateNotifier<Map<DashboardSection, TileConfig>> {
  TileConfigNotifier() : super(SettingsService.getTileConfigs());

  void setColor(DashboardSection section, int? color) {
    final current = state[section] ?? const TileConfig();
    state = {
      ...state,
      section: TileConfig(color: color, height: current.height),
    };
    SettingsService.setTileConfigs(state);
  }

  void setHeight(DashboardSection section, double? height) {
    final current = state[section] ?? const TileConfig();
    state = {
      ...state,
      section: TileConfig(color: current.color, height: height),
    };
    SettingsService.setTileConfigs(state);
  }
}

class DashboardSectionsNotifier
    extends StateNotifier<List<DashboardSection>> {
  DashboardSectionsNotifier() : super(SettingsService.getDashboardSections());

  void reorder(int oldIndex, int newIndex) {
    final list = [...state];
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    state = list;
    SettingsService.setDashboardSections(state);
  }

  void remove(DashboardSection section) {
    state = state.where((s) => s != section).toList();
    SettingsService.setDashboardSections(state);
  }

  void add(DashboardSection section) {
    if (!state.contains(section)) {
      state = [...state, section];
      SettingsService.setDashboardSections(state);
    }
  }

  void insertAt(DashboardSection section, int index) {
    if (!state.contains(section)) {
      final list = [...state];
      list.insert(index.clamp(0, list.length), section);
      state = list;
      SettingsService.setDashboardSections(state);
    }
  }

  List<DashboardSection> get available =>
      DashboardSection.values.where((s) => !state.contains(s)).toList();
}
