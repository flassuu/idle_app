import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';

class SettingsService {
  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static ThemeMode getThemeMode() {
    final v = _prefs.getInt('themeMode') ?? 0;
    return ThemeMode.values[v];
  }

  static Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setInt('themeMode', mode.index);

  static bool getAmoledMode() => _prefs.getBool('amoledMode') ?? false;
  static Future<void> setAmoledMode(bool v) =>
      _prefs.setBool('amoledMode', v);

  static FontSettings getFontSettings() {
    return FontSettings(
      heading1: _prefs.getString('fontHeading1') ?? 'sans-serif',
      heading2: _prefs.getString('fontHeading2') ?? 'sans-serif',
      body: _prefs.getString('fontBody') ?? 'sans-serif',
    );
  }

  static Future<void> setFontSettings(FontSettings f) async {
    await _prefs.setString('fontHeading1', f.heading1);
    await _prefs.setString('fontHeading2', f.heading2);
    await _prefs.setString('fontBody', f.body);
  }

  static Locale? getLocale() {
    final code = _prefs.getString('locale');
    return code != null ? Locale(code) : null;
  }

  static Future<void> setLocale(Locale? l) {
    if (l != null) return _prefs.setString('locale', l.languageCode);
    return _prefs.remove('locale');
  }

  static bool getDeveloperMode() => _prefs.getBool('developerMode') ?? false;
  static Future<void> setDeveloperMode(bool v) =>
      _prefs.setBool('developerMode', v);

  static DateTime? getCustomDate() {
    final s = _prefs.getString('customDate');
    return s != null ? DateTime.parse(s) : null;
  }

  static Future<void> setCustomDate(DateTime? d) {
    if (d != null) {
      return _prefs.setString('customDate', d.toIso8601String());
    }
    return _prefs.remove('customDate');
  }

  static WeekStart getWeekStart() {
    final v = _prefs.getInt('weekStart') ?? 0;
    return WeekStart.values[v];
  }

  static Future<void> setWeekStart(WeekStart w) =>
      _prefs.setInt('weekStart', w.index);

  static List<NavItemId> getNavToolbar() {
    final ids = _prefs.getStringList('navToolbar');
    if (ids == null) return NavItemId.defaultToolbar;
    return ids.map((id) => NavItemId.fromId(id)).toSet().toList();
  }

  static List<NavItemId> getNavFab() {
    final ids = _prefs.getStringList('navFab');
    if (ids == null) return NavItemId.defaultFab;
    final fab = ids.map((id) => NavItemId.fromId(id)).toSet().toList();
    final toolbar = getNavToolbar();
    return fab.where((item) => !toolbar.contains(item)).toList();
  }

  static Future<void> setNavBarConfig(
      List<String> toolbarIds, List<String> fabIds) async {
    await _prefs.setStringList('navToolbar', toolbarIds);
    await _prefs.setStringList('navFab', fabIds);
  }

  static Color? getSeedColor() {
    final v = _prefs.getInt('seedColor');
    return v != null ? Color(v) : null;
  }

  static Future<void> setSeedColor(Color? c) {
    if (c != null) return _prefs.setInt('seedColor', c.toARGB32());
    return _prefs.remove('seedColor');
  }

  static List<DashboardSection> getDashboardSections() {
    final ids = _prefs.getStringList('dashboardSections');
    if (ids == null) return DashboardSection.values.toList();
    return ids
        .map((id) => DashboardSection.values.firstWhere((s) => s.id == id, orElse: () => DashboardSection.tasks))
        .toList();
  }

  static Future<void> setDashboardSections(
      List<DashboardSection> sections) async {
    await _prefs.setStringList(
        'dashboardSections', sections.map((s) => s.id).toList());
  }

  static Map<DashboardSection, TileConfig> getTileConfigs() {
    final json = _prefs.getString('tileConfigs');
    if (json == null) return {};
    final Map<String, dynamic> decoded = jsonDecode(json);
    return decoded.entries.fold<Map<DashboardSection, TileConfig>>({}, (acc, e) {
      final section = DashboardSection.values.where((s) => s.id == e.key).firstOrNull;
      if (section != null) acc[section] = TileConfig.fromJson(e.value);
      return acc;
    });
  }

  static Future<void> setTileConfigs(
      Map<DashboardSection, TileConfig> configs) async {
    final map = configs.map((key, value) => MapEntry(key.id, value.toJson()));
    await _prefs.setString('tileConfigs', jsonEncode(map));
  }
}
