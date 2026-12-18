import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/notification_service.dart';
import '../core/services/settings_service.dart';
import '../core/widgets/dawn_atmosphere.dart';
import '../core/widgets/floating_dhikr_host.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class TarteelApp extends ConsumerStatefulWidget {
  const TarteelApp({super.key});

  @override
  ConsumerState<TarteelApp> createState() => _TarteelAppState();
}

class _TarteelAppState extends ConsumerState<TarteelApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await NotificationAndShortcutsService.instance.initialize(
        onShortcutSelected: (route) {
          ref.read(appRouterProvider).push(route);
        },
      );
      final s = ref.read(appSettingsProvider);
      await NotificationAndShortcutsService.instance
          .scheduleBackgroundDhikrReminders(
        enabled: s.floatingDhikrEnabled,
        intervalMinutes: s.floatingDhikrIntervalMinutes,
        voiceEnabled: s.floatingDhikrVoiceEnabled,
        enabledIndices: s.enabledBackgroundDhikrIndices,
        quietHoursEnabled: s.quietHoursEnabled,
        quietStartHour: s.quietHoursStartHour,
        quietEndHour: s.quietHoursEndHour,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'ترتيل | Tarteel',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.build(
        preset: settings.themePreset,
        isSeniorMode: settings.isSeniorMode,
      ),
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        // Respect the device's dynamic font size while capping extreme scales
        // (especially when Senior Mode already applies its own 1.32x scale).
        final clampedScaler = mediaQuery.textScaler.clamp(
          minScaleFactor: 0.85,
          maxScaleFactor: settings.isSeniorMode ? 1.2 : 1.45,
        );
        return MediaQuery(
          data: mediaQuery.copyWith(textScaler: clampedScaler),
          child: DawnAtmosphere(
            child: FloatingDhikrOverlayHost(
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
      routerConfig: router,
    );
  }
}
