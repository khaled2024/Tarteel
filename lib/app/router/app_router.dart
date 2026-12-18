import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/settings_service.dart';
import '../../features/adhkar/presentation/screens/adhkar_hub_screen.dart';
import '../../features/adhkar/presentation/screens/adhkar_reader_screen.dart';
import '../../features/adhkar/presentation/screens/background_dhikr_screen.dart';
import '../../features/adhkar/presentation/screens/mood_duas_screen.dart';
import '../../features/audio_player/presentation/widgets/mini_audio_bar.dart';
import '../../features/dua_sanctuary/presentation/screens/dua_sanctuary_screen.dart';
import '../../features/home/presentation/screens/micro_worship_screen.dart';
import '../../features/home/presentation/screens/tasbih_screen.dart';
import '../../features/home/presentation/screens/today_screen.dart';
import '../../features/khatmah/presentation/screens/khatmah_and_fasting_screen.dart';
import '../../features/names_and_hadith/presentation/screens/names_and_hadith_screens.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/prayer_and_qibla/presentation/screens/prayer_and_qibla_screen.dart';
import '../../features/quran/presentation/screens/kids_mind_map_screen.dart';
import '../../features/quran/presentation/screens/kids_quran_screen.dart';
import '../../features/quran/presentation/screens/quran_hub_screen.dart';
import '../../features/quran/presentation/screens/quran_reader_screen.dart';
import '../../features/quran/presentation/screens/quran_search_screen.dart';
import '../../features/radio/presentation/screens/radio_screen.dart';
import '../../features/radio/presentation/screens/reciters_library_screen.dart';
import '../../features/settings/presentation/screens/worship_and_more_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../theme/app_colors.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      // Strictly 4 Bottom Navigation Tabs (Blueprint Anti-Clutter Rule)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return TarteelMainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/quran',
                builder: (context, state) => const QuranHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/adhkar',
                builder: (context, state) => const AdhkarHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (context, state) => const WorshipAndMoreScreen(),
              ),
            ],
          ),
        ],
      ),

      // Focused Full-Screen Experiences (Progressive Disclosure)
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/quran/read',
        builder: (context, state) {
          final q = state.uri.queryParameters;
          return QuranReaderScreen(
            initialSurahId: int.tryParse(q['surah'] ?? ''),
            initialPage: int.tryParse(q['page'] ?? ''),
            initialAyah: int.tryParse(q['ayah'] ?? ''),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/quran/resume',
        redirect: (context, state) {
          final s = ref.read(appSettingsProvider);
          return '/quran/read?surah=${s.lastReadSurahId}&page=${s.lastReadPage}&ayah=${s.lastReadAyahNumber}';
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/quran/search',
        builder: (context, state) => const QuranSearchScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/adhkar/read/:slug',
        builder: (context, state) => AdhkarReaderScreen(
          categorySlug: state.pathParameters['slug'] ?? 'morning',
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/mood-duas',
        builder: (context, state) => const MoodDuasScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/background-dhikr',
        builder: (context, state) => const BackgroundDhikrScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/kids-quran',
        builder: (context, state) {
          final surah =
              int.tryParse(state.uri.queryParameters['surah'] ?? '') ?? 1;
          final ayah =
              int.tryParse(state.uri.queryParameters['ayah'] ?? '') ?? 1;
          return KidsQuranScreen(
            initialSurahId: surah,
            initialAyahNumber: ayah,
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/kids-mind-map',
        builder: (context, state) => const KidsMindMapScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/micro-worship',
        builder: (context, state) => const MicroWorshipScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/tasbih',
        builder: (context, state) => const TasbihScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/sanctuary',
        builder: (context, state) => const DuaSanctuaryScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/names-of-allah',
        builder: (context, state) => const NamesOfAllahScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/hadiths',
        builder: (context, state) => const HadithCollectionScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/radio',
        builder: (context, state) => const RadioScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/reciters',
        builder: (context, state) => const RecitersLibraryScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/prayer-qibla',
        builder: (context, state) => const PrayerAndQiblaScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/khatmah-fasting',
        builder: (context, state) => const KhatmahAndFastingScreen(),
      ),
    ],
  );
});

/// Main 4-Tab Sanctuary Shell with global MiniAudioBar above the bottom bar.
class TarteelMainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const TarteelMainShell({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final current = navigationShell.currentIndex;

    const tabs = [
      (
        icon: Icons.wb_twilight_outlined,
        activeIcon: Icons.wb_twilight_rounded,
        label: 'اليوم',
      ),
      (
        icon: Icons.auto_stories_outlined,
        activeIcon: Icons.auto_stories_rounded,
        label: 'القرآن',
      ),
      (
        icon: Icons.favorite_border_rounded,
        activeIcon: Icons.favorite_rounded,
        label: 'الأذكار',
      ),
      (
        icon: Icons.mosque_outlined,
        activeIcon: Icons.mosque_rounded,
        label: 'عباداتي',
      ),
    ];

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniAudioBar(),
          Container(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(
                top: BorderSide(color: c.borderSubtle, width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(tabs.length, (idx) {
                    final tab = tabs[idx];
                    final selected = idx == current;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          navigationShell.goBranch(
                            idx,
                            initialLocation: idx == current,
                          );
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            vertical: 7,
                            horizontal: 6,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? c.accentSoft : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                selected ? tab.activeIcon : tab.icon,
                                size: 22,
                                color: selected ? c.accent : c.textSecondary,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                tab.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      fontSize: 11,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color:
                                          selected ? c.accent : c.textSecondary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
