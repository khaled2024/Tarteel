import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/utils/arabic_normalizer.dart';

/// Eyes-Free Haptic Tasbih with animated 33-bead ring, swipeable Dhikrs,
/// session overflow badge (+N), and a dedicated Auto-Counter (العداد التلقائي) sheet.
class TasbihScreen extends ConsumerStatefulWidget {
  const TasbihScreen({super.key});

  @override
  ConsumerState<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends ConsumerState<TasbihScreen> {
  static const _phrases = [
    (
      text: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      target: 100,
      virtue: 'حُطّت خطاياه وإن كانت مثل زبد البحر (متفق عليه)',
    ),
    (
      text: 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
      target: 100,
      virtue: 'كان النبي ﷺ يستغفر الله ويتوب إليه في اليوم أكثر من سبعين مرة',
    ),
    (
      text: 'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَٰهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ',
      target: 33,
      virtue: 'أحب الكلام إلى الله أربع (صحيح مسلم)',
    ),
    (
      text: 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَىٰ نَبِيِّنَا مُحَمَّدٍ',
      target: 100,
      virtue: 'من صلى عليّ واحدة صلى الله عليه عشراً (صحيح مسلم)',
    ),
    (
      text: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      target: 33,
      virtue: 'كنزٌ من كنوز الجنة (متفق عليه)',
    ),
  ];

  final PageController _phraseController = PageController();
  int _selectedIdx = 0;
  int _count = 0;
  int _totalSession = 0;
  int? _customTarget;
  bool _eyesFreeDimMode = false;
  bool _hapticEnabled = true;

  int get _activeTarget => _customTarget ?? _phrases[_selectedIdx].target;

  @override
  void dispose() {
    _phraseController.dispose();
    super.dispose();
  }

  void _increment({int delta = 1}) {
    final target = _activeTarget;
    final next = _count + delta;
    if (next >= target) {
      if (_hapticEnabled) HapticFeedback.heavyImpact();
      ref.read(userDatabaseProvider).recordSpiritualActivity(adhkarDelta: 1);
      ref.read(userDataRevisionProvider.notifier).bump();
      setState(() {
        _count = next % target;
        _totalSession += delta;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(
              'تقبّل الله • أتممت ${ArabicNormalizer.toArabicDigits(target)} تسبيحة',
            ),
          ),
        );
      }
    } else {
      if (_hapticEnabled) HapticFeedback.lightImpact();
      setState(() {
        _count = next;
        _totalSession += delta;
      });
    }
  }

  void _openAutoCounterSheet() {
    final phrase = _phrases[_selectedIdx];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AutoCounterModal(
        dhikrText: phrase.text,
        initialTarget: _activeTarget,
        initialCount: _count,
        hapticEnabled: _hapticEnabled,
        onCompletedCounts: (addedCounts, finalCount, finalTarget) {
          if (addedCounts > 0) {
            ref
                .read(userDatabaseProvider)
                .recordSpiritualActivity(adhkarDelta: 1);
            ref.read(userDataRevisionProvider.notifier).bump();
          }
          setState(() {
            _count = finalCount;
            _totalSession += addedCounts;
            _customTarget = finalTarget;
          });
        },
      ),
    );
  }

  void _showPhraseAndTargetPicker() {
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Text(
                'اختر الذكر والهدف',
                style: Theme.of(ctx).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [33, 100, 200, 1000].map((t) {
                  final selected = _activeTarget == t;
                  return ChoiceChip(
                    label: Text('الهدف ${ArabicNormalizer.toArabicDigits(t)}'),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _customTarget = t);
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Divider(color: c.borderSubtle),
              const SizedBox(height: 8),
              ...List.generate(_phrases.length, (i) {
                final p = _phrases[i];
                final selected = i == _selectedIdx;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected ? c.gold : c.textSecondary,
                  ),
                  title: Text(
                    p.text,
                    style: TextStyle(
                      fontFamily: AppTypography.quranFont,
                      fontSize: 19,
                      color: c.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    p.virtue,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _phraseController.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                    );
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phrase = _phrases[_selectedIdx];
    final target = _activeTarget;
    final bg = _eyesFreeDimMode ? const Color(0xFF030706) : c.background;
    final fg = _eyesFreeDimMode ? const Color(0xFF9EB5AD) : c.textPrimary;
    final extraSession = _totalSession - _count;

    return Scaffold(
      backgroundColor: bg,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _increment,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Floating Circular Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CircleIconBtn(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'رجوع',
                      bg: _eyesFreeDimMode
                          ? const Color(0xFF0D1815)
                          : c.surface,
                      fg: fg,
                      border: c.borderSubtle,
                      onTap: () => Navigator.maybePop(context),
                    ),
                    Row(
                      children: [
                        _CircleIconBtn(
                          icon: Icons.refresh_rounded,
                          tooltip: 'تصفير العداد',
                          bg: _eyesFreeDimMode
                              ? const Color(0xFF0D1815)
                              : c.surface,
                          fg: fg,
                          border: c.borderSubtle,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _count = 0);
                          },
                        ),
                        const SizedBox(width: 8),
                        _CircleIconBtn(
                          icon: _eyesFreeDimMode
                              ? Icons.wb_sunny_outlined
                              : Icons.visibility_off_outlined,
                          tooltip: 'وضع خفض الإضاءة',
                          bg: _eyesFreeDimMode
                              ? const Color(0xFF0D1815)
                              : c.surface,
                          fg: _eyesFreeDimMode ? c.gold : fg,
                          border: c.borderSubtle,
                          onTap: () => setState(
                            () => _eyesFreeDimMode = !_eyesFreeDimMode,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CircleIconBtn(
                          icon: Icons.format_list_bulleted_rounded,
                          tooltip: 'قائمة الأذكار والأهداف',
                          bg: _eyesFreeDimMode
                              ? const Color(0xFF0D1815)
                              : c.surface,
                          fg: fg,
                          border: c.borderSubtle,
                          onTap: _showPhraseAndTargetPicker,
                        ),
                      ],
                    ),
                  ],
                ),

                // Swipeable Dhikr Title Area
                Expanded(
                  flex: 3,
                  child: PageView.builder(
                    controller: _phraseController,
                    itemCount: _phrases.length,
                    onPageChanged: (idx) {
                      setState(() {
                        _selectedIdx = idx;
                        _count = 0;
                        _customTarget = null;
                      });
                    },
                    itemBuilder: (context, idx) {
                      final p = _phrases[idx];
                      return Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                p.text,
                                textAlign: TextAlign.center,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTypography.quranFont,
                                  fontSize: 28,
                                  height: 1.75,
                                  color: fg,
                                ),
                              ),
                              const SizedBox(height: 8),
                              AnimatedOpacity(
                                opacity: _eyesFreeDimMode ? 0.45 : 1.0,
                                duration: const Duration(milliseconds: 220),
                                child: Text(
                                  p.virtue,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: _eyesFreeDimMode
                                            ? const Color(0xFF5D756D)
                                            : c.textSecondary,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Center Animated 33-Bead Tasbih + Crisp Counter + +N Session Badge
                Center(
                  child: SizedBox(
                    width: 248,
                    height: 248,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: _totalSession.toDouble()),
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          builder: (context, animatedStep, _) {
                            return CustomPaint(
                              size: const Size.square(248),
                              painter: _TasbihBeadsPainter(
                                step: animatedStep,
                                progress: (_count / target).clamp(0.0, 1.0),
                                beadColor: _eyesFreeDimMode
                                    ? const Color(0xFF1F3832)
                                    : c.surfaceElevated,
                                activeBeadColor: c.gold,
                                stringColor: c.gold.withValues(
                                  alpha: _eyesFreeDimMode ? 0.25 : 0.45,
                                ),
                                accentColor:
                                    _eyesFreeDimMode ? c.gold : c.accent,
                              ),
                            );
                          },
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 130),
                              transitionBuilder: (child, anim) {
                                return ScaleTransition(
                                  scale: Tween<double>(begin: 0.9, end: 1.0)
                                      .animate(anim),
                                  child: FadeTransition(
                                    opacity: anim,
                                    child: child,
                                  ),
                                );
                              },
                              child: Text(
                                ArabicNormalizer.toArabicDigits(_count),
                                key: ValueKey<int>(_count),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: AppTypography.uiFont,
                                  fontSize: 52,
                                  height: 1.1,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: fg,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (extraSession > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: c.goldSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '+${ArabicNormalizer.toArabicDigits(extraSession)}',
                                  style: TextStyle(
                                    fontFamily: AppTypography.uiFont,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: c.gold,
                                  ),
                                ),
                              )
                            else
                              Text(
                                'من ${ArabicNormalizer.toArabicDigits(target)}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: AppTypography.uiFont,
                                  fontSize: 13.5,
                                  height: 1.2,
                                  color: _eyesFreeDimMode
                                      ? const Color(0xFF6B857C)
                                      : c.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Controls: Haptic Toggle + Auto-Counter Pill + Dots
                Expanded(
                  flex: 2,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Auto-Counter Pill Button ("عداد تلقائي")
                          InkWell(
                            onTap: _openAutoCounterSheet,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: _eyesFreeDimMode
                                    ? const Color(0xFF0E1B18)
                                    : c.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: c.gold.withValues(alpha: 0.45),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: c.shadowColor,
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.timer_outlined,
                                    size: 18,
                                    color: c.gold,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'عداد تلقائي',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(color: fg),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Haptic feedback toggle circle
                          _CircleIconBtn(
                            icon: _hapticEnabled
                                ? Icons.vibration_rounded
                                : Icons.do_not_disturb_on_outlined,
                            tooltip:
                                _hapticEnabled ? 'إيقاف الاهتزاز' : 'تفعيل الاهتزاز',
                            bg: _eyesFreeDimMode
                                ? const Color(0xFF0E1B18)
                                : c.surface,
                            fg: _hapticEnabled ? c.accent : c.textSecondary,
                            border: c.borderSubtle,
                            onTap: () => setState(
                              () => _hapticEnabled = !_hapticEnabled,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Swipe Indicator Dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_phrases.length, (i) {
                          final active = i == _selectedIdx;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: active ? 20 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: active
                                  ? c.gold
                                  : c.textSecondary.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'اسحب يميناً أو يساراً لتغيير الذكر • المس أي مكان للعدّ',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: _eyesFreeDimMode
                                  ? const Color(0xFF597068)
                                  : c.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dedicated Auto-Counter Modal Sheet (العداد التلقائي) inspired by the reference,
/// upgraded with Tarteel's emerald-gold calm design, live status badge, speed selector,
/// target selector, haptic pulse, and seamless sync back to the main Tasbih.
class _AutoCounterModal extends StatefulWidget {
  final String dhikrText;
  final int initialTarget;
  final int initialCount;
  final bool hapticEnabled;
  final void Function(int addedCounts, int finalCount, int finalTarget)
      onCompletedCounts;

  const _AutoCounterModal({
    required this.dhikrText,
    required this.initialTarget,
    required this.initialCount,
    required this.hapticEnabled,
    required this.onCompletedCounts,
  });

  @override
  State<_AutoCounterModal> createState() => _AutoCounterModalState();
}

class _AutoCounterModalState extends State<_AutoCounterModal> {
  static const _intervalsMs = [1000, 1500, 2000, 3000];
  static const _targets = [33, 100, 200, 1000];

  Timer? _timer;
  late int _count;
  late int _target;
  late bool _haptic;
  int _intervalIdx = 0;
  int _addedInModal = 0;
  bool _isRunning = true;

  @override
  void initState() {
    super.initState();
    _count = widget.initialCount;
    _target = widget.initialTarget;
    _haptic = widget.hapticEnabled;
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    if (!_isRunning) return;
    _timer = Timer.periodic(
      Duration(milliseconds: _intervalsMs[_intervalIdx]),
      (_) {
        if (!mounted) return;
        if (_count >= _target) {
          if (_haptic) HapticFeedback.heavyImpact();
          setState(() => _isRunning = false);
          _timer?.cancel();
          return;
        }
        if (_haptic) HapticFeedback.selectionClick();
        setState(() {
          _count++;
          _addedInModal++;
          if (_count >= _target) {
            if (_haptic) HapticFeedback.heavyImpact();
            _isRunning = false;
            _timer?.cancel();
          }
        });
      },
    );
  }

  void _togglePlayPause() {
    HapticFeedback.lightImpact();
    setState(() {
      if (!_isRunning && _count >= _target) {
        _count = 0;
      }
      _isRunning = !_isRunning;
    });
    _startTimer();
  }

  void _cycleInterval() {
    HapticFeedback.selectionClick();
    setState(() {
      _intervalIdx = (_intervalIdx + 1) % _intervalsMs.length;
    });
    _startTimer();
  }

  void _cycleTarget() {
    HapticFeedback.selectionClick();
    final idx = _targets.indexOf(_target);
    setState(() {
      _target = _targets[(idx + 1) % _targets.length];
    });
  }

  String get _intervalLabel {
    return switch (_intervalsMs[_intervalIdx]) {
      1000 => 'مدة العد: ثانية واحدة',
      1500 => 'مدة العد: ثانية ونصف',
      2000 => 'مدة العد: ثانيتان',
      _ => 'مدة العد: ٣ ثوانٍ',
    };
  }

  void _closeAndSync() {
    _timer?.cancel();
    widget.onCompletedCounts(_addedInModal, _count, _target);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final progress = (_count / _target).clamp(0.0, 1.0);

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _timer?.cancel();
          widget.onCompletedCounts(_addedInModal, _count, _target);
        }
      },
      child: Container(
        height: MediaQuery.of(context).size.height * 0.86,
        decoration: BoxDecoration(
          color: c.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          border: Border(top: BorderSide(color: c.gold.withValues(alpha: 0.35))),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              children: [
                // Drag Handle
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.textSecondary.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 8),

                // Close Button
                Align(
                  alignment: Alignment.centerRight,
                  child: _CircleIconBtn(
                    icon: Icons.close_rounded,
                    tooltip: 'إغلاق',
                    bg: c.surface,
                    fg: c.textPrimary,
                    border: c.borderSubtle,
                    onTap: _closeAndSync,
                  ),
                ),

                const Spacer(),
                Text(
                  widget.dhikrText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTypography.quranFont,
                    fontSize: 27,
                    height: 1.75,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 32),

                // Large Animated Progress Ring
                SizedBox(
                  width: 224,
                  height: 224,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 224,
                        height: 224,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: progress),
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) {
                            return CircularProgressIndicator(
                              value: value == 0 ? 0.015 : value,
                              strokeWidth: 8,
                              backgroundColor: c.surfaceElevated,
                              color: _isRunning ? c.gold : c.accent,
                              strokeCap: StrokeCap.round,
                            );
                          },
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 160),
                        transitionBuilder: (child, anim) => ScaleTransition(
                          scale: Tween<double>(begin: 0.92, end: 1.0)
                              .animate(anim),
                          child: FadeTransition(opacity: anim, child: child),
                        ),
                        child: Text(
                          ArabicNormalizer.toArabicDigits(_count),
                          key: ValueKey<int>(_count),
                          style: TextStyle(
                            fontFamily: AppTypography.uiFont,
                            fontSize: 54,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // 3 Status Pills above Control Dock
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _StatusChip(
                      label: _count >= _target
                          ? 'اكتمل الهدف ✓'
                          : (_isRunning ? 'جارِ العد' : 'متوقف مؤقتاً'),
                      dotColor: _isRunning ? c.accent : c.gold,
                    ),
                    _StatusChip(
                      label: _intervalLabel,
                      onTap: _cycleInterval,
                    ),
                    _StatusChip(
                      label: 'الهدف ${ArabicNormalizer.toArabicDigits(_target)}',
                      onTap: _cycleTarget,
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Sleek Rounded Bottom Control Dock
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: c.borderSubtle),
                    boxShadow: [
                      BoxShadow(
                        color: c.shadowColor,
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _CircleIconBtn(
                        icon: _haptic
                            ? Icons.vibration_rounded
                            : Icons.volume_off_outlined,
                        tooltip: 'الاهتزاز مع كل عدة',
                        bg: c.surfaceElevated,
                        fg: _haptic ? c.accent : c.textSecondary,
                        border: c.borderSubtle,
                        onTap: () => setState(() => _haptic = !_haptic),
                      ),
                      GestureDetector(
                        onTap: _togglePlayPause,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: c.accent,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: c.onAccent,
                            size: 30,
                          ),
                        ),
                      ),
                      _CircleIconBtn(
                        icon: Icons.speed_rounded,
                        tooltip: 'تغيير سرعة العد',
                        bg: c.surfaceElevated,
                        fg: c.gold,
                        border: c.borderSubtle,
                        onTap: _cycleInterval,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color? dotColor;
  final VoidCallback? onTap;

  const _StatusChip({
    required this.label,
    this.dotColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleIconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color bg;
  final Color fg;
  final Color border;
  final VoidCallback onTap;

  const _CircleIconBtn({
    required this.icon,
    required this.tooltip,
    required this.bg,
    required this.fg,
    required this.border,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: border),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: fg, size: 20),
        ),
      ),
    );
  }
}

/// Draws a realistic 33-bead circular Tasbih with golden divider beads
/// and smooth bead movement on every tap.
class _TasbihBeadsPainter extends CustomPainter {
  final double step;
  final double progress;
  final Color beadColor;
  final Color activeBeadColor;
  final Color stringColor;
  final Color accentColor;

  const _TasbihBeadsPainter({
    required this.step,
    required this.progress,
    required this.beadColor,
    required this.activeBeadColor,
    required this.stringColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 18;
    const beadCount = 33;

    // 1. Subtle Tasbih cord
    final cordPaint = Paint()
      ..color = stringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, radius, cordPaint);

    // 2. Smooth progress arc inside the beads
    if (progress > 0) {
      final arcPaint = Paint()
        ..color = activeBeadColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - 14),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arcPaint,
      );
    }

    // 3. Rotating beads along the cord
    final anglePerBead = (2 * math.pi) / beadCount;
    final rotationOffset = step * anglePerBead;

    for (var i = 0; i < beadCount; i++) {
      final angle = -math.pi / 2 + (i * anglePerBead) + rotationOffset;
      final bx = center.dx + radius * math.cos(angle);
      final by = center.dy + radius * math.sin(angle);
      final pos = Offset(bx, by);

      final isDividerBead = i % 11 == 0;
      final isTopActive = (angle - (-math.pi / 2)).abs() % (2 * math.pi) < 0.14;
      final beadRadius = isDividerBead ? 7.8 : (isTopActive ? 7.2 : 5.6);

      canvas.drawCircle(
        pos.translate(0, 1.5),
        beadRadius,
        Paint()..color = Colors.black.withValues(alpha: 0.18),
      );

      final fillColor = isDividerBead
          ? activeBeadColor
          : (isTopActive ? accentColor : beadColor);
      canvas.drawCircle(pos, beadRadius, Paint()..color = fillColor);

      canvas.drawCircle(
        pos.translate(-beadRadius * 0.28, -beadRadius * 0.28),
        beadRadius * 0.28,
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TasbihBeadsPainter oldDelegate) =>
      oldDelegate.step != step ||
      oldDelegate.progress != progress ||
      oldDelegate.beadColor != beadColor;
}
