import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/dawn_atmosphere.dart';

/// Calm, uncluttered persistent mini audio player above the bottom navigation bar.
/// Tap the track area to open playback controls (style, speed, sleep timer).
class MiniAudioBar extends ConsumerWidget {
  const MiniAudioBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioControllerProvider);
    if (!audio.hasActiveSession) return const SizedBox.shrink();

    final c = context.colors;
    final ctrl = ref.read(audioControllerProvider.notifier);

    return Container(
      decoration: BoxDecoration(
        color: c.isDark
            ? Colors.white.withValues(alpha: 0.08)
            : c.surface,
        border: Border(
          top: BorderSide(color: c.borderSubtle, width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: 8,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: audio.isWaitingForUserRepeat ? c.goldSoft : c.accentSoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: audio.isLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: c.accent,
                    ),
                  )
                : (audio.isPlaying && !audio.isWaitingForUserRepeat
                      ? DawnAudioWave(active: true, color: c.gold)
                      : Icon(
                          audio.isWaitingForUserRepeat
                              ? Icons.record_voice_over_rounded
                              : (audio.mode == TarteelAudioMode.liveRadio
                                    ? Icons.radio_rounded
                                    : Icons.graphic_eq_rounded),
                          color: audio.isWaitingForUserRepeat
                              ? c.gold
                              : c.accent,
                          size: 19,
                        )),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _showAudioControlsSheet(context, ref),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      audio.isWaitingForUserRepeat
                          ? 'ردّد الآية الآن... (${ArabicNormalizer.toArabicDigits(audio.repeatPauseSecondsRemaining)} ث)'
                          : audio.titleAr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: audio.isWaitingForUserRepeat
                                ? c.gold
                                : c.textPrimary,
                          ),
                    ),
                    Text(
                      audio.errorMessage ?? audio.subtitleAr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'خيارات الصوت والمؤقت',
            visualDensity: VisualDensity.compact,
            onPressed: () => _showAudioControlsSheet(context, ref),
            icon: Icon(
              audio.sleepTimerEndsAt != null
                  ? Icons.timer_rounded
                  : Icons.tune_rounded,
              size: 20,
              color: audio.sleepTimerEndsAt != null ? c.gold : c.textSecondary,
            ),
          ),
          IconButton(
            tooltip: audio.isPlaying ? 'إيقاف مؤقت' : 'تشغيل',
            onPressed: ctrl.togglePlayPause,
            icon: Icon(
              audio.isWaitingForUserRepeat
                  ? Icons.skip_next_rounded
                  : (audio.isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_fill_rounded),
              size: 32,
              color: c.accent,
            ),
          ),
          IconButton(
            tooltip: 'إغلاق المشغل',
            visualDensity: VisualDensity.compact,
            onPressed: ctrl.stop,
            icon: Icon(
              Icons.close_rounded,
              size: 20,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  void _showAudioControlsSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return Consumer(
          builder: (ctx, sheetRef, _) {
            final audio = sheetRef.watch(audioControllerProvider);
            final ctrl = sheetRef.read(audioControllerProvider.notifier);
            final c = ctx.colors;
            const speeds = [0.75, 1.0, 1.25, 1.5, 2.0];

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s24,
                  AppSpacing.s8,
                  AppSpacing.s24,
                  AppSpacing.s24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      audio.titleAr,
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      audio.subtitleAr,
                      style: Theme.of(ctx).textTheme.bodyMedium,
                    ),
                    if (audio.mode != TarteelAudioMode.liveRadio) ...[
                      const SizedBox(height: AppSpacing.s16),
                      Text(
                        'نمط التلاوة',
                        style: Theme.of(ctx).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ChoiceChip(
                            label: const Text('تلاوة متصلة'),
                            selected:
                                audio.mode != TarteelAudioMode.muallimRepeat,
                            onSelected: (_) =>
                                ctrl.switchRecitationStyle(muallimMode: false),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('وضع المعلم (ترديد)'),
                            selected:
                                audio.mode == TarteelAudioMode.muallimRepeat,
                            onSelected: (_) =>
                                ctrl.switchRecitationStyle(muallimMode: true),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      Text(
                        'سرعة التلاوة',
                        style: Theme.of(ctx).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final s in speeds)
                            ChoiceChip(
                              label: Text(
                                '${ArabicNormalizer.toArabicDigits(s == s.roundToDouble() ? s.round() : s)}×',
                              ),
                              selected: (s - audio.playbackSpeed).abs() < 0.05,
                              onSelected: (_) => ctrl.setPlaybackSpeed(s),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.s16),
                    Text(
                      'مؤقت النوم الهادئ',
                      style: Theme.of(ctx).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final mins in [10, 20, 30, 45, 60])
                          ActionChip(
                            label: Text(
                              '${ArabicNormalizer.toArabicDigits(mins)} دقيقة',
                            ),
                            onPressed: () {
                              ctrl.setSleepTimer(Duration(minutes: mins));
                              Navigator.pop(ctx);
                            },
                          ),
                        if (audio.sleepTimerEndsAt != null)
                          ActionChip(
                            backgroundColor: c.goldSoft,
                            label: const Text('إلغاء المؤقت'),
                            onPressed: () {
                              ctrl.setSleepTimer(null);
                              Navigator.pop(ctx);
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
