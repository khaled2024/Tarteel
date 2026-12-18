import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/share_card_sheet.dart';
import '../../../../core/widgets/verified_source_badge.dart';

/// "كيف تشعر الآن؟" (Mood & Situation Duas)
/// Pairs a comforting Quranic Ayah (with 1-tap recitation) + verified Prophetic Duas
/// for the user's exact emotional or life state.
class MoodDuasScreen extends ConsumerStatefulWidget {
  const MoodDuasScreen({super.key});

  @override
  ConsumerState<MoodDuasScreen> createState() => _MoodDuasScreenState();
}

class _MoodDuasScreenState extends ConsumerState<MoodDuasScreen> {
  static const _moods = [
    (key: 'anxiety', label: 'قلق وخوف', icon: Icons.air_rounded, surah: 13, ayah: 28),
    (key: 'sadness', label: 'ضيق وحزن', icon: Icons.water_drop_outlined, surah: 93, ayah: 5),
    (key: 'gratitude', label: 'امتنان ونعمة', icon: Icons.auto_awesome_rounded, surah: 14, ayah: 7),
    (key: 'exam', label: 'امتحان أو مقابلة', icon: Icons.school_outlined, surah: 20, ayah: 25),
    (key: 'rizq', label: 'طلب رزق وفرج', icon: Icons.wb_twilight_rounded, surah: 65, ayah: 3),
    (key: 'illness', label: 'مرض وألم', icon: Icons.healing_outlined, surah: 26, ayah: 80),
    (key: 'insomnia', label: 'أرق الليل', icon: Icons.bedtime_outlined, surah: 25, ayah: 47),
    (key: 'travel', label: 'سفر وطريق', icon: Icons.flight_takeoff_rounded, surah: 11, ayah: 41),
    (key: 'anger', label: 'غضب وانفعال', icon: Icons.spa_outlined, surah: 3, ayah: 134),
    (key: 'guidance', label: 'حيرة واستخارة', icon: Icons.explore_outlined, surah: 18, ayah: 10),
  ];

  int _selectedIdx = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final contentDb = ref.watch(contentDatabaseProvider);
    final mood = _moods[_selectedIdx];

    final comfortingAyah = contentDb.getAyahBySurahAndNumber(
      mood.surah,
      mood.ayah,
    );
    final duas = contentDb.getAdhkarByMood(mood.key);

    return Scaffold(
      appBar: AppBar(
        title: const Text('كيف تشعر الآن؟'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s24,
            AppSpacing.s8,
            AppSpacing.s24,
            AppSpacing.s32,
          ),
          children: [
            Text(
              'اختر ما يمر به قلبك الآن لنعرض لك آية تطمئنك وأدعية نبوية موثقة:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.s16),

            // Tappable Mood Chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(_moods.length, (i) {
                final m = _moods[i];
                final selected = i == _selectedIdx;
                return ChoiceChip(
                  avatar: Icon(
                    m.icon,
                    size: 17,
                    color: selected ? c.accent : c.textSecondary,
                  ),
                  label: Text(m.label),
                  selected: selected,
                  selectedColor: c.accentSoft,
                  onSelected: (_) => setState(() => _selectedIdx = i),
                );
              }),
            ),
            const SizedBox(height: AppSpacing.s24),

            // Comforting Quranic Ayah Card + Calm Recitation button
            if (comfortingAyah != null) ...[
              CalmCard(
                padding: const EdgeInsets.all(AppSpacing.s24),
                borderColor: c.gold.withValues(alpha: 0.45),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_stories_rounded, color: c.gold, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'رسالة قرآنية لقلبك',
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                color: c.gold,
                              ),
                        ),
                        const Spacer(),
                        IconButton.filledTonal(
                          tooltip: 'استماع هادئ للآية',
                          style: IconButton.styleFrom(
                            backgroundColor: c.accentSoft,
                            foregroundColor: c.accent,
                          ),
                          onPressed: () {
                            ref.read(audioControllerProvider.notifier).playAyah(
                                  surahId: comfortingAyah.surahId,
                                  surahName: comfortingAyah.surahNameAr ?? '',
                                  ayahNumber: comfortingAyah.ayahNumber,
                                  endAyahNumber: comfortingAyah.ayahNumber,
                                );
                          },
                          icon: const Icon(Icons.volume_up_rounded, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    Text(
                      '﴿${comfortingAyah.textUthmani}﴾',
                      textAlign: TextAlign.center,
                      style: AppTypography.quranTextStyle(c, fontSize: 25),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    Text(
                      comfortingAyah.tafsirMuyassar,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    Center(
                      child: VerifiedSourceBadge(
                        source:
                            'سورة ${comfortingAyah.surahNameAr ?? ''} • آية ${ArabicNormalizer.toArabicDigits(comfortingAyah.ayahNumber)}',
                        virtue: comfortingAyah.tafsirMuyassar,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
            ],

            Text(
              'أدعية مأثورة لحال «${mood.label}»',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s12),

            ...duas.map((d) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: CalmCard(
                  padding: const EdgeInsets.all(AppSpacing.s24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: VerifiedSourceBadge(
                                source: d.source,
                                virtue: d.virtue,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              ShareCardSheet.show(
                                context,
                                headerLabel: 'دعاء • ${mood.label}',
                                mainArabicText: d.textAr,
                                sourceLabel: d.source,
                                reflectionOrTranslation: d.virtue,
                              );
                            },
                            icon: Icon(
                              Icons.ios_share_rounded,
                              size: 18,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      Text(
                        d.textAr,
                        style: AppTypography.dhikrTextStyle(c, fontSize: 22),
                      ),
                      if (d.virtue.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.s12),
                        Text(
                          d.virtue,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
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
