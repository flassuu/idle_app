import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dynamic_color/dynamic_color.dart';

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
    final seedColor = ref.watch(seedColorProvider);

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        return NotificationListener<NavigationNotification>(
          onNotification: (notification) {
            debugPrint('══ NavigationNotification: canHandlePop=${notification.canHandlePop} ══');
            return false;
          },
          child: MaterialApp.router(
            title: 'IDLE',
            locale: locale,
            debugShowCheckedModeBanner: false,
            onNavigationNotification: (notification) {
              debugPrint('══ NavigationNotification: canHandlePop=${notification.canHandlePop} (FORCING true) ══');
              SystemNavigator.setFrameworkHandlesBack(true);
              return true;
            },
            theme: AppTheme.light(
              fonts: fonts,
              amoled: amoled,
              seedColor: seedColor,
              dynamicScheme: seedColor == null ? lightDynamic : null,
            ),
            darkTheme: AppTheme.dark(
              fonts: fonts,
              amoled: amoled,
              seedColor: seedColor,
              dynamicScheme: seedColor == null ? darkDynamic : null,
            ),
            themeMode: themeMode,
            routerConfig: appRouterProvider,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        );
      },
    );
  }
}
