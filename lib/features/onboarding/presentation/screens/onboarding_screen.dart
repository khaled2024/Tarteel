import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/dawn_atmosphere.dart';

/// Serene, poetic 3-step Dawn Serenity Onboarding:
/// 1) Breathing Celestial Mihrab Sanctuary welcome
/// 2) Live-preview Theme Studio (all 4 themes + Senior Comfort toggle)
/// 3) Calm Offline City & GPS setup + zero-ads pledge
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

  static const int _totalPages = 3;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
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
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _prevPage() {
    HapticFeedback.selectionClick();
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final isLast = _currentPage == _totalPages - 1;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            // ── Minimal Top Bar ──
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'تَرتيل',
                    style: TextStyle(
                      fontFamily: 'ScheherazadeNew',
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: c.gold,
                      height: 1.3,
                    ),
                  ),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    opacity: isLast ? 0 : 1,
                    child: IgnorePointer(
                      ignoring: isLast,
                      child: TextButton(
                        onPressed: _finishOnboarding,
                        child: Text(
                          'تخطي',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(color: c.textSecondary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── 3 Serene Parallax Slides ──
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
                      final opacity = 1.0 - (delta * 0.50);
                      return Opacity(
                        opacity: opacity,
                        child: Transform.scale(scale: scale, child: child),
                      );
                    },
                    child: switch (idx) {
                      0 => _buildSlide1Welcome(context, c),
                      1 => _buildSlide2ThemeStudio(context, settings, c),
                      _ => _buildSlide3CitySetup(context, settings, c),
                    },
                  );
                },
              ),
            ),

            // ── Serene Bottom Navigation Bar ──
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Progress Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_totalPages, (idx) {
                      final active = idx == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 28 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active
                              ? c.gold
                              : c.textSecondary.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 22),

                  // Back + Primary Golden CTA
                  Row(
                    children: [
                      AnimatedSize(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        child: _currentPage > 0
                            ? Padding(
                                padding:
                                    const EdgeInsetsDirectional.only(end: 12),
                                child: SizedBox(
                                  width: 52,
                                  height: 52,
                                  child: IconButton(
                                    onPressed: _prevPage,
                                    style: IconButton.styleFrom(
                                      backgroundColor: c.isDark
                                          ? Colors.white.withValues(alpha: 0.08)
                                          : c.surface,
                                      foregroundColor: c.textPrimary,
                                      side: BorderSide(color: c.borderSubtle),
                                    ),
                                    icon: const Icon(
                                      Icons.arrow_back_rounded,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: FilledButton(
                            onPressed: _nextPage,
                            style: FilledButton.styleFrom(
                              backgroundColor: c.gold,
                              foregroundColor: c.isDark
                                  ? c.background
                                  : const Color(0xFFFFFCF7),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                              elevation: 0,
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: Row(
                                key: ValueKey(isLast),
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    isLast ? 'ابدأ رحلتك مع تَرتيل' : 'التالي',
                                    style: const TextStyle(
                                      fontFamily: AppTypography.uiFont,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    isLast
                                        ? Icons.auto_awesome_rounded
                                        : Icons.arrow_forward_rounded,
                                    size: 19,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Slide 1: Serene Breathing Mihrab + Sacred Verse
  Widget _buildSlide1Welcome(BuildContext context, TarteelPalette c) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _ambientController,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(_ambientController.value);
              return Transform.translate(
                offset: Offset(0, -math.sin(t * math.pi) * 6),
                child: SizedBox(
                  width: 210,
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Soft breathing halo
                      Container(
                        width: 170 + (t * 24),
                        height: 170 + (t * 24),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              c.gold.withValues(alpha: 0.16 + (t * 0.08)),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      CustomPaint(
                        size: const Size(188, 210),
                        painter: _SereneMihrabPainter(
                          gold: c.gold,
                          fillColor: c.isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : c.surface.withValues(alpha: 0.85),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_stories_outlined,
                            color: c.gold,
                            size: 32,
                          ),
                          const SizedBox(height: 14),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 26),
                            child: Text(
                              'أَلَا بِذِكْرِ اللَّهِ\nتَطْمَئِنُّ الْقُلُوبُ',
                              textAlign: TextAlign.center,
                              style: AppTypography.quranTextStyle(
                                c,
                                fontSize: 19,
                                height: 1.85,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 36),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const DawnVerseOrnament(size: 13),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'مصحفك وأذكارك في سكينة',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'ScheherazadeNew',
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const DawnVerseOrnament(size: 13),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'مصحف المدينة بالرسم العثماني، أذكار موثقة، ومواقيت دقيقة — كلها بدون إنترنت ولا إعلانات.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: c.textSecondary,
                  height: 1.7,
                ),
          ),
        ],
      ),
    );
  }

  /// Slide 2: Live Interactive Theme Studio (4 Themes + Senior Comfort)
  Widget _buildSlide2ThemeStudio(
    BuildContext context,
    AppSettingsState settings,
    TarteelPalette c,
  ) {
    final ctrl = ref.read(appSettingsProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 12),
          Text(
            'اختر راحتك البصرية',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'ScheherazadeNew',
              fontSize: 31,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'اضغط على أي مظهر لتجربته فوراً، ويمكنك التبديل في أي وقت.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 26),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.32,
            children: TarteelThemePreset.values.map((preset) {
              final swatch = TarteelPalette.fromPreset(preset);
              final selected = settings.themePreset == preset;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  ctrl.setThemePreset(preset);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: swatch.background,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: selected ? c.gold : swatch.borderSubtle,
                      width: selected ? 2.0 : 1.0,
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: c.gold.withValues(alpha: 0.22),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: swatch.gold.withValues(alpha: 0.22),
                              border: Border.all(color: swatch.gold, width: 1.4),
                            ),
                            child: selected
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: swatch.gold,
                                  )
                                : null,
                          ),
                          Container(
                            width: 34,
                            height: 5,
                            decoration: BoxDecoration(
                              color: swatch.gold.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            preset.labelAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTypography.uiFont,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: swatch.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            preset.descriptionAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTypography.uiFont,
                              fontSize: 10.5,
                              color: swatch.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          CalmCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            borderRadius: 20,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(Icons.accessibility_new_rounded, color: c.gold),
              title: const Text('وضع كبار السن'),
              subtitle: const Text('خطوط أكبر وتباين أوضح للوالدين'),
              value: settings.isSeniorMode,
              onChanged: ctrl.toggleSeniorMode,
            ),
          ),
        ],
      ),
    );
  }

  /// Slide 3: Calm Offline City & GPS Setup
  Widget _buildSlide3CitySetup(
    BuildContext context,
    AppSettingsState settings,
    TarteelPalette c,
  ) {
    final ctrl = ref.read(appSettingsProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: _ambientController,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(_ambientController.value);
              return Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.goldSoft,
                  border: Border.all(
                    color: c.gold.withValues(alpha: 0.35 + (t * 0.25)),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: c.gold.withValues(alpha: 0.16 + (t * 0.12)),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: Icon(Icons.explore_outlined, size: 32, color: c.gold),
              );
            },
          ),
          const SizedBox(height: 20),
          Text(
            'مواقيتك وقبلتك بدقة',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'ScheherazadeNew',
              fontSize: 31,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'اختر مدينتك لحساب أوقات الصلاة والثلث الأخير بدون إنترنت.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 22),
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
                        setState(() => _detectedByGps = true);
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(res.messageAr)),
                        );
                      }
                    },
              style: OutlinedButton.styleFrom(
                foregroundColor: c.gold,
                side: BorderSide(color: c.gold.withValues(alpha: 0.45)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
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
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: kPresetCities.take(8).map((city) {
              final selected = settings.cityNameAr == city.nameAr;
              return ChoiceChip(
                label: Text(city.nameAr),
                selected: selected,
                selectedColor: c.goldSoft,
                labelStyle: TextStyle(
                  fontFamily: AppTypography.uiFont,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? c.gold : c.textBody,
                ),
                side: BorderSide(
                  color: selected
                      ? c.gold.withValues(alpha: 0.55)
                      : c.borderSubtle,
                ),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  ctrl.setCityPreset(city);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 26),
          Text(
            'عهد تَرتيل: خالٍ من الإعلانات • يعمل بدون إنترنت • بدون تسجيل دخول',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: c.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}

/// Custom-painted serene Islamic pointed Mihrab arch with inner hairline contour.
class _SereneMihrabPainter extends CustomPainter {
  final Color gold;
  final Color fillColor;

  const _SereneMihrabPainter({
    required this.gold,
    required this.fillColor,
  });

  Path _archPath(Size size, double inset) {
    final w = size.width;
    final h = size.height;
    final l = inset;
    final r = w - inset;
    final b = h - inset;
    final topY = inset;
    final shoulderY = h * 0.44;
    final cornerR = 20.0;

    return Path()
      ..moveTo(l + cornerR, b)
      ..lineTo(r - cornerR, b)
      ..quadraticBezierTo(r, b, r, b - cornerR)
      ..lineTo(r, shoulderY)
      ..cubicTo(r, h * 0.22, w * 0.68, topY + 12, w / 2, topY)
      ..cubicTo(w * 0.32, topY + 12, l, h * 0.22, l, shoulderY)
      ..lineTo(l, b - cornerR)
      ..quadraticBezierTo(l, b, l + cornerR, b)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outer = _archPath(size, 2);
    final inner = _archPath(size, 10);

    canvas.drawPath(
      outer,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      outer,
      Paint()
        ..color = gold.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawPath(
      inner,
      Paint()
        ..color = gold.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _SereneMihrabPainter oldDelegate) =>
      oldDelegate.gold != gold || oldDelegate.fillColor != fillColor;
}
