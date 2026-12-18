import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/widgets/dawn_atmosphere.dart';

/// Elevated, theme-aware animated Splash Screen matching Tarteel's Dawn Serenity aesthetic:
/// 1) Expanding warm golden aura
/// 2) Pointed Islamic Mihrab arch draws smoothly along its golden contour
/// 3) Three harmonic Tarteel recitation bars rise gracefully inside the arch
/// 4) "تَرتيل" calligraphy + ornaments fade & glide in smoothly
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _navTimer;

  late final Animation<double> _auraScale;
  late final Animation<double> _archDraw;
  late final Animation<double> _innerFade;
  late final Animation<double> _barsRise;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _auraScale = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
    );
    _archDraw = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.08, 0.68, curve: Curves.easeInOutCubic),
    );
    _innerFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.32, 0.78, curve: Curves.easeOut),
    );
    _barsRise = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.45, 0.88, curve: Curves.easeOutBack),
    );
    _titleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.55, 0.96, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 0.96, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();

    _navTimer = Timer(const Duration(milliseconds: 1950), () {
      if (!mounted) return;
      final doneOnboarding =
          ref.read(appSettingsProvider).hasCompletedOnboarding;
      context.go(doneOnboarding ? '/today' : '/onboarding');
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 3),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Soft expanding golden halo
                      Transform.scale(
                        scale: 0.75 + (_auraScale.value * 0.35),
                        child: Opacity(
                          opacity: _auraScale.value * 0.45,
                          child: Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  c.gold.withValues(alpha: 0.38),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      CustomPaint(
                        size: const Size(128, 146),
                        painter: _DawnSplashMihrabPainter(
                          archProgress: _archDraw.value,
                          innerOpacity: _innerFade.value,
                          barsProgress: _barsRise.value,
                          gold: c.gold,
                          fillColor: c.isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : c.surface.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  FadeTransition(
                    opacity: _titleFade,
                    child: SlideTransition(
                      position: _titleSlide,
                      child: Column(
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const DawnVerseOrnament(size: 14),
                              const SizedBox(width: 12),
                              Text(
                                'تَرتيل',
                                style: TextStyle(
                                  fontFamily: 'ScheherazadeNew',
                                  fontSize: 44,
                                  fontWeight: FontWeight.w700,
                                  height: 1.25,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const DawnVerseOrnament(size: 14),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'القرآن الكريم • الأذكار • السكينة',
                            style: TextStyle(
                              fontFamily: AppTypography.uiFont,
                              fontSize: 13.5,
                              letterSpacing: 0.3,
                              color: c.gold.withValues(alpha: 0.90),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(flex: 3),
                  // Subtle golden loading hairline at bottom
                  Padding(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: SizedBox(
                      width: 68,
                      height: 2.5,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: _controller.value,
                          backgroundColor: c.borderSubtle,
                          valueColor: AlwaysStoppedAnimation<Color>(c.gold),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DawnSplashMihrabPainter extends CustomPainter {
  final double archProgress;
  final double innerOpacity;
  final double barsProgress;
  final Color gold;
  final Color fillColor;

  const _DawnSplashMihrabPainter({
    required this.archProgress,
    required this.innerOpacity,
    required this.barsProgress,
    required this.gold,
    required this.fillColor,
  });

  Path _buildMihrab(Size size, double inset) {
    final w = size.width;
    final h = size.height;
    final l = inset;
    final r = w - inset;
    final b = h - inset;
    final topY = inset;
    final shoulderY = h * 0.45;
    const cornerR = 16.0;

    return Path()
      ..moveTo(l + cornerR, b)
      ..lineTo(r - cornerR, b)
      ..quadraticBezierTo(r, b, r, b - cornerR)
      ..lineTo(r, shoulderY)
      ..cubicTo(r, h * 0.22, w * 0.68, topY + 10, w / 2, topY)
      ..cubicTo(w * 0.32, topY + 10, l, h * 0.22, l, shoulderY)
      ..lineTo(l, b - cornerR)
      ..quadraticBezierTo(l, b, l + cornerR, b)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outer = _buildMihrab(size, 4);
    final inner = _buildMihrab(size, 12);

    // Subtle frosted fill fades in
    if (innerOpacity > 0) {
      canvas.drawPath(
        outer,
        Paint()
          ..color = fillColor.withValues(alpha: fillColor.a * innerOpacity)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        inner,
        Paint()
          ..color = gold.withValues(alpha: 0.24 * innerOpacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    // Animated golden outer Mihrab contour drawing along path
    if (archProgress > 0) {
      final strokePaint = Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      for (final metric in outer.computeMetrics()) {
        final extracted = metric.extractPath(0, metric.length * archProgress);
        canvas.drawPath(extracted, strokePaint);
      }
    }

    // Three harmonic recitation bars rising gracefully in the center
    if (barsProgress > 0) {
      final p = barsProgress.clamp(0.0, 1.0);
      final cx = size.width / 2;
      final baseY = size.height * 0.72;
      final barPaint = Paint()
        ..color = gold.withValues(alpha: 0.95)
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round;

      final heights = [20.0 * p, 34.0 * p, 20.0 * p];
      final offsets = [-14.0, 0.0, 14.0];
      for (int i = 0; i < 3; i++) {
        canvas.drawLine(
          Offset(cx + offsets[i], baseY),
          Offset(cx + offsets[i], baseY - heights[i]),
          barPaint,
        );
      }

      // Delicate glowing star dot at arch apex
      canvas.drawCircle(
        Offset(cx, size.height * 0.28),
        3.2 * p,
        Paint()..color = gold.withValues(alpha: 0.9 * p),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DawnSplashMihrabPainter oldDelegate) =>
      oldDelegate.archProgress != archProgress ||
      oldDelegate.innerOpacity != innerOpacity ||
      oldDelegate.barsProgress != barsProgress ||
      oldDelegate.gold != gold;
}
