import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/widgets/tarteel_brand_mark.dart';

/// Calm, interactive, animated Onboarding tailored for Tarteel:
/// - 4 pages with smooth parallax transitions & gentle breathing vector art
/// - Interactive theme & Senior Comfort Mode preview on Page 3
/// - Offline Prayer & Qibla city selection on Page 4
/// - Zero login wall, zero ads, instant start.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _ambientController;
  int _currentPage = 0;
  bool _detectingLocation = false;
  bool _detectedByGps = false;

  static const int _totalPages = 4;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  void _finishOnboarding() {
    HapticFeedback.mediumImpact();
    ref.read(appSettingsProvider.notifier).completeOnboarding();
    context.go('/today');
  }

  void _nextPage() {
    HapticFeedback.lightImpact();
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final isLast = _currentPage == _totalPages - 1;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: Brand mark + Skip button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      TarteelBrandMark(size: 34),
                      SizedBox(width: 10),
                      Text(
                        'ترتيل',
                        style: TextStyle(
                          fontFamily: 'ScheherazadeNew',
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (!isLast)
                    TextButton(
                      onPressed: _finishOnboarding,
                      child: Text(
                        'تخطي',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: c.textSecondary,
                            ),
                      ),
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),

            // Onboarding Pages with smooth parallax scale + fade
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _totalPages,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (context, idx) {
                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, child) {
                      double delta = 0;
                      if (_pageController.positions.length == 1 &&
                          _pageController.position.haveDimensions) {
                        delta = ((_pageController.page ??
                                    _currentPage.toDouble()) -
                                idx)
                            .abs()
                            .clamp(0.0, 1.0);
                      }
                      final scale = 1.0 - (delta * 0.05);
                      final opacity = 1.0 - (delta * 0.35);
                      return Opacity(
                        opacity: opacity,
                        child: Transform.scale(scale: scale, child: child),
                      );
                    },
                    child: switch (idx) {
                      0 => _buildSlide1Mushaf(context, c),
                      1 => _buildSlide2AdhkarAndDay(context, c),
                      2 => _buildSlide3ThemesAndSenior(context, settings, c),
                      _ => _buildSlide4CityAndPledge(context, settings, c),
                    },
                  );
                },
              ),
            ),

            // Animated Indicator Dots + Primary Thumb-Zone CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_totalPages, (idx) {
                      final active = idx == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? c.gold
                              : c.textSecondary.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      onPressed: _nextPage,
                      style: FilledButton.styleFrom(
                        backgroundColor: c.accent,
                        foregroundColor: c.onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Row(
                          key: ValueKey(isLast),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isLast ? 'ابدأ رحلتك مع ترتيل' : 'التالي',
                              style: const TextStyle(
                                fontFamily: AppTypography.uiFont,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              isLast
                                  ? Icons.auto_awesome_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlide1Mushaf(BuildContext context, TarteelPalette c) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _ambientController,
            builder: (context, _) {
              final floatY = math.sin(_ambientController.value * math.pi) * 6;
              return Transform.translate(
                offset: Offset(0, -floatY),
                child: Container(
                  width: 210,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: c.gold.withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: c.gold.withValues(alpha: 0.14),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.goldSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'سورة الفاتحة',
                          style: TextStyle(
                            fontFamily: 'ScheherazadeNew',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: c.gold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ١\nٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ ٢',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'KFGQPCHafs',
                          fontSize: 19,
                          height: 1.9,
                          color: c.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 36),
          Text(
            'مصحف المدينة بين يديك',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 12),
          Text(
            '٦٠٤ صفحات بالرسم العثماني الأصلي، ٥ طرق قراءة مرنة، التفسير الميسر، والمصحف المعلم — كلها تعمل بدون إنترنت.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }

  Widget _buildSlide2AdhkarAndDay(BuildContext context, TarteelPalette c) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _ambientController,
            builder: (context, _) {
              final pulse = 1.0 + (_ambientController.value * 0.05);
              return Transform.scale(
                scale: pulse,
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        c.accent.withValues(alpha: 0.16),
                        c.gold.withValues(alpha: 0.14),
                      ],
                    ),
                    border: Border.all(
                      color: c.gold.withValues(alpha: 0.35),
                      width: 1.4,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        Icons.wb_twilight_rounded,
                        size: 68,
                        color: c.gold,
                      ),
                      Positioned(
                        top: 26,
                        right: 28,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: c.surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: c.shadowColor,
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.verified_rounded,
                            size: 18,
                            color: c.accent,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 24,
                        left: 28,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: c.surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: c.shadowColor,
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.self_improvement_rounded,
                            size: 18,
                            color: c.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 36),
          Text(
            'رفيق يومك الهادئ',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 12),
          Text(
            'شاشة رئيسية تتغير حسب وقتك وموسمك الهجري، أذكار موثقة المصادر بعداد لمس مريح، وجلسة «معايا دقيقة» وسط زحام يومك.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }

  Widget _buildSlide3ThemesAndSenior(
    BuildContext context,
    AppSettingsState settings,
    TarteelPalette c,
  ) {
    final ctrl = ref.read(appSettingsProvider.notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'اختر راحتك البصرية',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'جرّب المظهر الذي يريح عينك الآن، ويمكنك تغييره في أي وقت.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Row(
            children: TarteelThemePreset.values.map((preset) {
              final swatch = TarteelPalette.fromPreset(preset);
              final selected = settings.themePreset == preset;
              final isLast = preset == TarteelThemePreset.values.last;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: isLast ? 0 : 10),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ctrl.setThemePreset(preset);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        color: swatch.background,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? c.gold : swatch.borderSubtle,
                          width: selected ? 2.2 : 1.0,
                        ),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: c.gold.withValues(alpha: 0.22),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: swatch.accent,
                            child: selected
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: swatch.onAccent,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            preset.labelAr,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppTypography.uiFont,
                              fontSize: 12.5,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: swatch.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.borderSubtle),
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(Icons.accessibility_new_rounded, color: c.gold),
              title: const Text('تفعيل وضع كبار السن'),
              subtitle: const Text('خطوط كبيرة واضحة وواجهة مبسطة للوالدين'),
              value: settings.isSeniorMode,
              onChanged: ctrl.toggleSeniorMode,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlide4CityAndPledge(
    BuildContext context,
    AppSettingsState settings,
    TarteelPalette c,
  ) {
    final ctrl = ref.read(appSettingsProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 12),
          Icon(Icons.explore_rounded, size: 48, color: c.gold),
          const SizedBox(height: 14),
          Text(
            'اختر مدينتك',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'لحساب مواقيت الصلاة والثلث الأخير والقبلة بدقة ١٠٠٪ بدون إنترنت:',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _detectingLocation
                  ? null
                  : () async {
                      setState(() => _detectingLocation = true);
                      final res = await LocationService.detectCurrentLocation();
                      if (!mounted) return;
                      setState(() => _detectingLocation = false);
                      if (res.success &&
                          res.latitude != null &&
                          res.longitude != null) {
                        ctrl.setCustomCoordinates(
                          latitude: res.latitude!,
                          longitude: res.longitude!,
                          methodKey: res.methodKey ?? 'muslim_world_league',
                          cityNameAr: res.cityNameAr ?? 'موقعي الحالي (GPS)',
                        );
                        setState(() {
                          _detectedByGps = true;
                        });
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(res.messageAr)),
                        );
                      }
                    },
              style: OutlinedButton.styleFrom(
                foregroundColor: c.accent,
                side: BorderSide(color: c.gold.withValues(alpha: 0.55)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: _detectingLocation
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded, size: 18),
              label: Text(
                _detectedByGps
                    ? 'تم تحديد موقعك: ${settings.cityNameAr} ✓'
                    : 'تحديد موقعي تلقائياً (GPS)',
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: kPresetCities.take(8).map((city) {
              final selected = settings.cityNameAr == city.nameAr;
              return ChoiceChip(
                label: Text(city.nameAr),
                selected: selected,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  ctrl.setCityPreset(city);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.gold.withValues(alpha: 0.32)),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_outlined, color: c.accent, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'عهد ترتيل: خالٍ تماماً من الإعلانات المزعجة، يعمل بدون إنترنت، ولا يطلب تسجيل دخول.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: c.textPrimary,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
