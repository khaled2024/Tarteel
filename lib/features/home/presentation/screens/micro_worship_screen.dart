import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';

/// "معايا دقيقة" (1-Minute Micro-Worship)
/// A serene 60-second spiritual session for busy moments:
/// 1) 10x Istighfar -> 2) 10x Salawat -> 3) Comprehensive Peaceful Dua -> Warm Completion Peak-End Card.
class MicroWorshipScreen extends ConsumerStatefulWidget {
  const MicroWorshipScreen({super.key});

  @override
  ConsumerState<MicroWorshipScreen> createState() => _MicroWorshipScreenState();
}

class _MicroWorshipScreenState extends ConsumerState<MicroWorshipScreen> {
  static const _steps = [
    (
      title: 'الخطوة ١ من ٣ • تخلية القلب بالاستغفار',
      dhikr: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
      target: 10,
      hint: 'المس الدائرة مع كل نفس هادئ لتخفف عن قلبك أعباء اليوم',
    ),
    (
      title: 'الخطوة ٢ من ٣ • نور الصلاة على النبي ﷺ',
      dhikr: 'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَىٰ نَبِيِّنَا مُحَمَّدٍ',
      target: 10,
      hint: 'من صلى عليّ صلاةً صلى الله عليه بها عشراً وكُفي همّه',
    ),
    (
      title: 'الخطوة ٣ من ٣ • دعاء جامع للسكينة والتيسير',
      dhikr:
          'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَىٰ نَفْسِي طَرْفَةَ عَيْنٍ.',
      target: 1,
      hint: 'اقرأه بقلب حاضر موقن بالإجابة ثم اضغط إتمام',
    ),
  ];

  int _stepIndex = 0;
  int _count = 0;
  int _elapsedSeconds = 0;
  bool _completed = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_completed && mounted) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onTapProgress() {
    if (_completed) return;
    HapticFeedback.lightImpact();

    final currentStep = _steps[_stepIndex];
    final nextCount = _count + 1;

    if (nextCount >= currentStep.target) {
      HapticFeedback.mediumImpact();
      if (_stepIndex < _steps.length - 1) {
        setState(() {
          _stepIndex++;
          _count = 0;
        });
      } else {
        _timer?.cancel();
        ref.read(userDatabaseProvider).recordSpiritualActivity(
              microSessionDelta: 1,
            );
        ref.read(userDataRevisionProvider.notifier).bump();
        setState(() {
          _count = currentStep.target;
          _completed = true;
        });
      }
    } else {
      setState(() => _count = nextCount);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isSenior = ref.watch(appSettingsProvider).isSeniorMode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('معايا دقيقة'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                ),
                child: Text(
                  '${ArabicNormalizer.toArabicDigits(_elapsedSeconds)} ث',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: c.accent,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: _completed
              ? _buildCompletionState(context, c)
              : _buildActiveSession(context, c, isSenior),
        ),
      ),
    );
  }

  Widget _buildActiveSession(
    BuildContext context,
    TarteelPalette c,
    bool isSenior,
  ) {
    final step = _steps[_stepIndex];
    final progress = (_count / step.target).clamp(0.0, 1.0);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _onTapProgress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: List.generate(_steps.length, (i) {
              final active = i <= _stepIndex;
              return Expanded(
                child: Container(
                  height: 6,
                  margin: EdgeInsets.only(left: i == _steps.length - 1 ? 0 : 8),
                  decoration: BoxDecoration(
                    color: active ? c.accent : c.surfaceElevated,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: AppSpacing.s24),
          Text(
            step.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: c.gold,
                ),
          ),
          const SizedBox(height: AppSpacing.s16),
          Expanded(
            child: CalmCard(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    step.dhikr,
                    textAlign: TextAlign.center,
                    style: AppTypography.dhikrTextStyle(
                      c,
                      fontSize: 25,
                      isSeniorMode: isSenior,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  Text(
                    step.hint,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          Center(
            child: SizedBox(
              width: 148,
              height: 148,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 148,
                    height: 148,
                    child: CircularProgressIndicator(
                      value: progress == 0 ? 0.04 : progress,
                      strokeWidth: 8,
                      backgroundColor: c.surfaceElevated,
                      color: c.accent,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Container(
                    width: 122,
                    height: 122,
                    decoration: BoxDecoration(
                      color: c.accent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: c.accent.withValues(alpha: 0.25),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          step.target == 1
                              ? 'إتمام'
                              : '${ArabicNormalizer.toArabicDigits(_count)} / ${ArabicNormalizer.toArabicDigits(step.target)}',
                          style: TextStyle(
                            fontFamily: AppTypography.uiFont,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: c.onAccent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'المس في أي مكان',
                          style: TextStyle(
                            fontFamily: AppTypography.uiFont,
                            fontSize: 11,
                            color: c.onAccent.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
        ],
      ),
    );
  }

  Widget _buildCompletionState(BuildContext context, TarteelPalette c) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CalmCard(
          padding: const EdgeInsets.all(AppSpacing.s32),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: c.goldSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: c.gold,
                  size: 36,
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              Text(
                'تقبّل الله دقيقتك المباركة',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'في أقل من دقيقة استغفرت الله عشراً، وصليت على نبيه ﷺ عشراً، وفوّضت شأنك كله للحي القيوم. حضورك الصادق اليوم خطوة عظيمة.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.s24),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                ),
                child: Text(
                  'أُضيفت الجلسة بهدوء إلى خريطتك الروحانية',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: c.accent,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s24),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          style: FilledButton.styleFrom(
            backgroundColor: c.accent,
            foregroundColor: c.onAccent,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.innerRadius),
            ),
          ),
          child: const Text('العودة بقلب مطمئن'),
        ),
      ],
    );
  }
}
