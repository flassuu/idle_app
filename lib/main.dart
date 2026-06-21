import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/localization/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/settings/settings_providers.dart';
import 'core/settings/settings_service.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SettingsService.init();
  runApp(const ProviderScope(child: IDLEApp()));
}

class IDLEApp extends ConsumerWidget {
  const IDLEApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
