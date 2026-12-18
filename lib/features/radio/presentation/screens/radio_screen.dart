import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/dawn_atmosphere.dart';

/// Live Quran Radio (إذاعة القرآن الكريم مباشر ٢٤ ساعة) + Preferred Sheikh & Sleep Mode.
class RadioScreen extends ConsumerWidget {
  const RadioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final audio = ref.watch(audioControllerProvider);
    final audioCtrl = ref.read(audioControllerProvider.notifier);
    final settings = ref.watch(appSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('إذاعة القرآن الكريم والقراء'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s24),
          children: [
            CalmCard(
              padding: const EdgeInsets.all(AppSpacing.s24),
              gradient: c.isDark
                  ? LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        Colors.white.withValues(alpha: 0.10),
                        c.gold.withValues(alpha: 0.08),
                      ],
                    )
                  : const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [Color(0xFF17453A), Color(0xFF0C231E)],
                    ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.radio_rounded,
                        color: Color(0xFFE5C48F),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'بث قرآني هادئ في الخلفية',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF6F1E7),
                          ),
                        ),
                      ),
                      if (audio.mode == TarteelAudioMode.liveRadio &&
                          audio.isPlaying)
                        FilledButton.tonal(
                          onPressed: audioCtrl.stop,
                          child: const Text('إيقاف'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'استمع لتلاوات متواصلة أثناء العمل أو القيادة أو قبل النوم مع إمكانية ضبط مؤقت النوم التلقائي.',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.6,
                      color: Color(0xFFC2D6CE),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final mins in [15, 30, 60])
                        ActionChip(
                          label: Text(
                            'مؤقت نوم ${ArabicNormalizer.toArabicDigits(mins)} د',
                          ),
                          onPressed: () {
                            audioCtrl.setSleepTimer(Duration(minutes: mins));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'تم ضبط مؤقت النوم على ${ArabicNormalizer.toArabicDigits(mins)} دقيقة',
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),

            Text(
              'المحطات الإذاعية المباشرة',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s12),

            ...kRadioStations.map((station) {
              final isCurrent = audio.mode == TarteelAudioMode.liveRadio &&
                  audio.titleAr == station.titleAr;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: CalmCard(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  borderColor:
                      isCurrent ? c.gold.withValues(alpha: 0.55) : null,
                  onTap: () => isCurrent && audio.isPlaying
                      ? audioCtrl.togglePlayPause()
                      : audioCtrl.playRadio(station),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isCurrent ? c.goldSoft : c.accentSoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: isCurrent && audio.isPlaying
                            ? DawnAudioWave(active: true, color: c.gold)
                            : Icon(
                                Icons.play_arrow_rounded,
                                color: isCurrent ? c.gold : c.accent,
                                size: 28,
                              ),
                      ),
                      const SizedBox(width: AppSpacing.s16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              station.titleAr,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              station.subtitleAr,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: AppSpacing.s16),
            Text(
              'القارئ الافتراضي للمصحف والمصحف المعلم',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s12),

            ...kReciters.map((r) {
              final selected = settings.selectedReciterId == r.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CalmCard(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  borderColor:
                      selected ? c.accent.withValues(alpha: 0.5) : null,
                  onTap: () => ref
                      .read(appSettingsProvider.notifier)
                      .setSelectedReciter(r.id),
                  child: Row(
                    children: [
                      Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.record_voice_over_outlined,
                        color: selected ? c.accent : c.textSecondary,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.nameAr,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            Text(
                              r.styleAr,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
