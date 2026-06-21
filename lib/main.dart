import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/localization/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/settings/app_clock.dart';
import 'core/settings/settings_providers.dart';
import 'core/settings/settings_service.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SettingsService.init();
  runApp(const ProviderScope(child: IDLEApp()));
}

class IDLEApp extends ConsumerStatefulWidget {
  const IDLEApp({super.key});

  @override
  ConsumerState<IDLEApp> createState() => _IDLEAppState();
}

class _IDLEAppState extends ConsumerState<IDLEApp> {
  @override
  Widget build(BuildContext context) {
    ref.listen(themeModeProvider,
        (_, next) => SettingsService.setThemeMode(next));
    ref.listen(amoledModeProvider,
        (_, next) => SettingsService.setAmoledMode(next));
    ref.listen(localeProvider, (_, next) => SettingsService.setLocale(next));
    ref.listen(developerModeProvider,
        (_, next) => SettingsService.setDeveloperMode(next));
    ref.listen(weekStartProvider,
        (_, next) => SettingsService.setWeekStart(next));
    ref.listen(
        customDateProvider, (_, next) => SettingsService.setCustomDate(next));

    final themeMode = ref.watch(themeModeProvider);
    final amoled = ref.watch(amoledModeProvider);
    final fonts = ref.watch(fontSettingsProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'IDLE',
      locale: locale,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(fonts: fonts, amoled: amoled),
      darkTheme: AppTheme.dark(fonts: fonts, amoled: amoled),
      themeMode: themeMode,
      routerConfig: appRouterProvider,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
