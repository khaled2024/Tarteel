import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/database/models/content_models.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';

/// Refined, Apple-Books-inspired Quran Reader Settings Sheet:
/// - Constrained below status bar with pinned header & live animated Ayah preview
/// - Visual paper-swatch cards for the 3 themes
/// - Soft grouped surface sections & custom animated pills (no clunky default chips)
/// - Crisp high-contrast font size control with -/+ step buttons
/// - Gentle staggered entrance & selection micro-animations + subtle haptics
class ReaderSettingsSheet extends ConsumerWidget {
  final List<AyahEntity> pageAyahs;
  final SurahEntity headerSurah;
  final int autoScrollSpeed;
  final ValueChanged<int> onAutoScrollSpeedChanged;

  const ReaderSettingsSheet({
    super.key,
    required this.pageAyahs,
    required this.headerSurah,
    required this.autoScrollSpeed,
    required this.onAutoScrollSpeedChanged,
  });

  static Future<void> show(
    BuildContext context, {
    required List<AyahEntity> pageAyahs,
    required SurahEntity headerSurah,
    required int autoScrollSpeed,
    required ValueChanged<int> onAutoScrollSpeedChanged,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReaderSettingsSheet(
        pageAyahs: pageAyahs,
        headerSurah: headerSurah,
        autoScrollSpeed: autoScrollSpeed,
        onAutoScrollSpeedChanged: onAutoScrollSpeedChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    var localAutoScrollSpeed = autoScrollSpeed;
    final settings = ref.watch(appSettingsProvider);
    final settingsCtrl = ref.read(appSettingsProvider.notifier);
    final audioState = ref.watch(audioControllerProvider);
    final userDb = ref.watch(userDatabaseProvider);
    ref.watch(userDataRevisionProvider);

    final isCurrentReciterDownloaded = userDb.isSurahDownloaded(
      settings.selectedReciterId,
      headerSurah.id,
      headerSurah.ayahCount,
    );

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      minChildSize: 0.55,
      maxChildSize: 0.92,
      expand: false,
      builder: (ctx, scrollController) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: c.gold.withValues(alpha: 0.25))),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 28,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                // Subtle Drag Handle
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),

                // Pinned Calm Sheet Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: c.goldSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.auto_stories_rounded, color: c.gold, size: 19),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'إعدادات المصحف والقراءة',
                              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              'سورة ${headerSurah.nameAr} • ${settings.readingMode.labelAr}',
                              style: Theme.of(ctx).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'إغلاق',
                        onPressed: () => Navigator.pop(ctx),
                        style: IconButton.styleFrom(
                          backgroundColor: c.surface,
                          foregroundColor: c.textSecondary,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 19),
                      ),
                    ],
                  ),
                ),

                // Live Animated Mushaf Preview Strip
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _LiveAyahPreviewCard(settings: settings),
                ),

                Divider(color: c.borderSubtle, height: 1),

                // Scrollable Grouped Sections with gentle staggered entrance
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    children: [
                      // Section 1: Reading Modes
                      _AnimatedSection(
                        delayMs: 0,
                        title: 'طريقة القراءة',
                        icon: Icons.chrome_reader_mode_outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: QuranReadingMode.values.map((mode) {
                                return _CalmSelectablePill(
                                  label: mode.labelAr,
                                  selected: settings.readingMode == mode,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    settingsCtrl.setReadingMode(mode);
                                  },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 10),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              child: Text(
                                settings.readingMode.descriptionAr,
                                key: ValueKey(settings.readingMode),
                                style: Theme.of(ctx).textTheme.labelSmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section 2: Page Theme (Visual Paper Swatches)
                      _AnimatedSection(
                        delayMs: 45,
                        title: 'مظهر الصفحة',
                        icon: Icons.palette_outlined,
                        child: Row(
                          children: TarteelThemePreset.values.map((preset) {
                            final isLast = preset == TarteelThemePreset.values.last;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(left: isLast ? 0 : 10),
                                child: _ThemeSwatchCard(
                                  preset: preset,
                                  selected: settings.themePreset == preset,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    settingsCtrl.setThemePreset(preset);
                                  },
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section 3: Quran Font & Size
                      _AnimatedSection(
                        delayMs: 90,
                        title: 'الخط وحجم الآيات',
                        icon: Icons.text_fields_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: QuranFontFamily.values.map((f) {
                                return _CalmSelectablePill(
                                  label: f.labelAr,
                                  selected: settings.quranFontFamily == f,
                                  useGoldAccent: true,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    settingsCtrl.setQuranFontFamily(f);
                                  },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                _StepFontButton(
                                  label: 'أ-',
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    settingsCtrl.setQuranFontSize(
                                      settings.quranFontSize - 2,
                                    );
                                  },
                                ),
                                Expanded(
                                  child: SliderTheme(
                                    data: SliderTheme.of(ctx).copyWith(
                                      trackHeight: 4,
                                      activeTrackColor: c.accent,
                                      inactiveTrackColor:
                                          c.accent.withValues(alpha: 0.16),
                                      thumbColor: c.accent,
                                      overlayColor:
                                          c.accent.withValues(alpha: 0.12),
                                      activeTickMarkColor: Colors.transparent,
                                      inactiveTickMarkColor: Colors.transparent,
                                    ),
                                    child: Slider(
                                      value: settings.quranFontSize,
                                      min: 18,
                                      max: 42,
                                      divisions: 12,
                                      onChanged: settingsCtrl.setQuranFontSize,
                                    ),
                                  ),
                                ),
                                _StepFontButton(
                                  label: 'أ+',
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    settingsCtrl.setQuranFontSize(
                                      settings.quranFontSize + 2,
                                    );
                                  },
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  width: 38,
                                  padding: const EdgeInsets.symmetric(vertical: 5),
                                  decoration: BoxDecoration(
                                    color: c.goldSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    ArabicNormalizer.toArabicDigits(
                                      settings.quranFontSize.round(),
                                    ),
                                    style: Theme.of(ctx)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(color: c.gold),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section 4: Reading Aids (Tajweed, Surah Theme, Auto-Scroll)
                      _AnimatedSection(
                        delayMs: 135,
                        title: 'مساعدات القراءة والتدبر',
                        icon: Icons.auto_awesome_outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _CompactToggleRow(
                              title: 'التجويد الملوّن الهادئ',
                              subtitle: 'تلوين الغنة والقلقلة والمدود بألوان مريحة',
                              value: settings.showTajweedColors,
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                settingsCtrl.toggleTajweedColors(v);
                              },
                            ),
                            Divider(color: c.borderSubtle, height: 20),
                            _CompactToggleRow(
                              title: 'إظهار محور السورة داخل المصحف',
                              subtitle: 'إخفاؤها يجعل الصفحة مطابقة للطبعة الورقية',
                              value: settings.showSurahThemeBanner,
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                settingsCtrl.toggleSurahThemeBanner(v);
                              },
                            ),
                            Divider(color: c.borderSubtle, height: 22),
                            Text(
                              'التمرير التلقائي بدون لمس',
                              style: Theme.of(ctx).textTheme.labelLarge,
                            ),
                            const SizedBox(height: 10),
                            StatefulBuilder(
                              builder: (context, setLocalState) {
                                return Row(
                                  children: [
                                    for (final item in [
                                      (0, 'إيقاف'),
                                      (1, 'هادئ'),
                                      (2, 'متوسط'),
                                      (3, 'سريع'),
                                    ])
                                      Expanded(
                                        child: Padding(
                                          padding: EdgeInsets.only(
                                            left: item.$1 == 3 ? 0 : 8,
                                          ),
                                          child: _CalmSelectablePill(
                                            label: item.$2,
                                            selected:
                                                localAutoScrollSpeed == item.$1,
                                            centered: true,
                                            useGoldAccent: true,
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              setLocalState(() {
                                                localAutoScrollSpeed = item.$1;
                                              });
                                              onAutoScrollSpeedChanged(item.$1);
                                            },
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section 5: Reciter, Continuous vs Muallim Style & Playback Speed
                      _AnimatedSection(
                        delayMs: 180,
                        title: 'القارئ وأسلوب وسرعة التلاوة',
                        icon: Icons.record_voice_over_outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: kReciters.map((r) {
                                final isDownloaded = userDb.isSurahDownloaded(
                                  r.id,
                                  headerSurah.id,
                                  headerSurah.ayahCount,
                                );
                                return _CalmSelectablePill(
                                  label: r.nameAr,
                                  selected: settings.selectedReciterId == r.id,
                                  trailingIcon: isDownloaded
                                      ? Icons.check_circle_rounded
                                      : null,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    settingsCtrl.setSelectedReciter(r.id);
                                  },
                                );
                              }).toList(),
                            ),
                            Divider(color: c.borderSubtle, height: 22),
                            Text(
                              'أسلوب التلاوة',
                              style: Theme.of(ctx).textTheme.labelLarge,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _CalmSelectablePill(
                                    label: 'تلاوة متصلة',
                                    selected: audioState.mode !=
                                        TarteelAudioMode.muallimRepeat,
                                    centered: true,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      if (audioState.hasActiveSession &&
                                          audioState.mode !=
                                              TarteelAudioMode.liveRadio) {
                                        ref
                                            .read(
                                              audioControllerProvider.notifier,
                                            )
                                            .switchRecitationStyle(
                                              muallimMode: false,
                                            );
                                      } else if (pageAyahs.isNotEmpty) {
                                        ref
                                            .read(
                                              audioControllerProvider.notifier,
                                            )
                                            .playAyah(
                                              surahId: pageAyahs.first.surahId,
                                              surahName: headerSurah.nameAr,
                                              ayahNumber:
                                                  pageAyahs.first.ayahNumber,
                                              endAyahNumber:
                                                  headerSurah.ayahCount,
                                              muallimMode: false,
                                            );
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _CalmSelectablePill(
                                    label: 'المصحف المعلم',
                                    selected: audioState.mode ==
                                        TarteelAudioMode.muallimRepeat,
                                    centered: true,
                                    useGoldAccent: true,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      if (audioState.hasActiveSession &&
                                          audioState.mode !=
                                              TarteelAudioMode.liveRadio) {
                                        ref
                                            .read(
                                              audioControllerProvider.notifier,
                                            )
                                            .switchRecitationStyle(
                                              muallimMode: true,
                                            );
                                      } else if (pageAyahs.isNotEmpty) {
                                        ref
                                            .read(
                                              audioControllerProvider.notifier,
                                            )
                                            .playAyah(
                                              surahId: pageAyahs.first.surahId,
                                              surahName: headerSurah.nameAr,
                                              ayahNumber:
                                                  pageAyahs.first.ayahNumber,
                                              endAyahNumber:
                                                  headerSurah.ayahCount,
                                              muallimMode: true,
                                              repeatPerAyah: 2,
                                            );
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            Divider(color: c.borderSubtle, height: 22),
                            Text(
                              'سرعة الصوت',
                              style: Theme.of(ctx).textTheme.labelLarge,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                for (final speed in [0.75, 1.0, 1.25, 1.5, 2.0])
                                  Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        left: speed == 2.0 ? 0 : 6,
                                      ),
                                      child: _CalmSelectablePill(
                                        label:
                                            '${ArabicNormalizer.toArabicDigits(speed == speed.roundToDouble() ? speed.round() : speed)}×',
                                        selected:
                                            (audioState.playbackSpeed - speed)
                                                    .abs() <
                                                0.05,
                                        centered: true,
                                        useGoldAccent: true,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          ref
                                              .read(
                                                audioControllerProvider
                                                    .notifier,
                                              )
                                              .setPlaybackSpeed(speed);
                                        },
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

                // Pinned Thumb-Zone Action Footer (equal-width, crystal-clear text)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border(top: BorderSide(color: c.borderSubtle)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: FilledButton(
                            onPressed: pageAyahs.isEmpty
                                ? null
                                : () {
                                    HapticFeedback.lightImpact();
                                    final isMuallim = audioState.mode ==
                                        TarteelAudioMode.muallimRepeat;
                                    Navigator.pop(ctx);
                                    if (isMuallim) {
                                      ref
                                          .read(
                                            audioControllerProvider.notifier,
                                          )
                                          .switchRecitationStyle(
                                            muallimMode: false,
                                          );
                                    } else {
                                      ref
                                          .read(
                                            audioControllerProvider.notifier,
                                          )
                                          .playAyah(
                                            surahId: pageAyahs.first.surahId,
                                            surahName: headerSurah.nameAr,
                                            ayahNumber:
                                                pageAyahs.first.ayahNumber,
                                            endAyahNumber:
                                                headerSurah.ayahCount,
                                            muallimMode: true,
                                            repeatPerAyah: 2,
                                          );
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              backgroundColor: c.accent,
                              foregroundColor: c.onAccent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    audioState.mode ==
                                            TarteelAudioMode.muallimRepeat
                                        ? Icons.playlist_play_rounded
                                        : Icons.record_voice_over_rounded,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    audioState.mode ==
                                            TarteelAudioMode.muallimRepeat
                                        ? 'رجوع لتلاوة متصلة'
                                        : 'المصحف المعلم',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton(
                            onPressed: (audioState.downloadProgress != null ||
                                    isCurrentReciterDownloaded)
                                ? null
                                : () {
                                    HapticFeedback.lightImpact();
                                    ref
                                        .read(audioControllerProvider.notifier)
                                        .downloadSurahOffline(headerSurah.id);
                                  },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isCurrentReciterDownloaded
                                  ? c.accent
                                  : c.textPrimary,
                              disabledForegroundColor: c.accent,
                              backgroundColor: isCurrentReciterDownloaded
                                  ? c.accentSoft
                                  : null,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              side: BorderSide(
                                color: isCurrentReciterDownloaded
                                    ? c.accent.withValues(alpha: 0.45)
                                    : c.gold.withValues(alpha: 0.45),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isCurrentReciterDownloaded
                                        ? Icons.check_circle_rounded
                                        : Icons.download_for_offline_outlined,
                                    size: 18,
                                    color: isCurrentReciterDownloaded
                                        ? c.accent
                                        : null,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    audioState.downloadProgress != null
                                        ? 'تحميل ${ArabicNormalizer.toArabicDigits((audioState.downloadProgress! * 100).round())}%'
                                        : (isCurrentReciterDownloaded
                                              ? 'تم تحميل ${headerSurah.nameAr}'
                                              : 'تحميل ${headerSurah.nameAr}'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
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
      },
    );
  }
}

/// Live animated preview of how the Mushaf text looks with current font, size & theme.
class _LiveAyahPreviewCard extends StatelessWidget {
  final AppSettingsState settings;

  const _LiveAyahPreviewCard({required this.settings});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final paperColor = switch (settings.themePreset) {
      TarteelThemePreset.warmCream => const Color(0xFFFCF8EE),
      TarteelThemePreset.sepiaPaper => const Color(0xFFF6EBD5),
      TarteelThemePreset.deepOled => const Color(0xFF0A1613),
    };

    final sampleText = settings.quranFontFamily == QuranFontFamily.kfgqpcHafs
        ? 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ١'
        : 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝١';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: paperColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.gold.withValues(alpha: 0.42)),
      ),
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        style: AppTypography.quranTextStyle(
          c,
          fontSize: settings.quranFontSize.clamp(18, 32),
          isSeniorMode: settings.isSeniorMode,
          fontFamily: settings.quranFontFamily.fontFamily,
          height: 1.75,
        ),
        child: Text(
          sampleText,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

/// Gentle staggered fade + subtle vertical slide entrance for each grouped section.
class _AnimatedSection extends StatelessWidget {
  final int delayMs;
  final String title;
  final IconData icon;
  final Widget child;

  const _AnimatedSection({
    required this.delayMs,
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 280 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, t, inner) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 10),
            child: inner,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: c.gold),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// Visual paper-swatch card for selecting Warm Cream / Deep OLED / Sepia Paper.
class _ThemeSwatchCard extends StatelessWidget {
  final TarteelThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeSwatchCard({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final swatch = TarteelPalette.fromPreset(preset);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: swatch.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? c.gold : swatch.borderSubtle,
              width: selected ? 2.0 : 1.0,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: c.gold.withValues(alpha: 0.22),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: swatch.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: swatch.gold,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                preset.labelAr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTypography.uiFont,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: swatch.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom calm animated pill replacing clunky default Material ChoiceChips.
class _CalmSelectablePill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool centered;
  final bool useGoldAccent;
  final IconData? trailingIcon;
  final VoidCallback onTap;

  const _CalmSelectablePill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.centered = false,
    this.useGoldAccent = false,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final activeBg = useGoldAccent ? c.gold : c.accent;
    final activeFg = useGoldAccent
        ? (c.isDark ? const Color(0xFF0B1714) : Colors.white)
        : c.onAccent;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.01 : 1.0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? activeBg : c.surfaceElevated,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? activeBg : c.borderSubtle,
            ),
          ),
          alignment: centered ? Alignment.center : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: centered
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTypography.uiFont,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? activeFg : c.textBody,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 6),
                Icon(
                  trailingIcon,
                  size: 15,
                  color: selected ? activeFg : c.accent,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StepFontButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _StepFontButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 38,
        height: 36,
        decoration: BoxDecoration(
          color: c.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.borderSubtle),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ),
    );
  }
}

class _CompactToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _CompactToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 2),
              Text(subtitle, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Switch.adaptive(value: value, onChanged: onChanged),
      ],
    );
  }
}
