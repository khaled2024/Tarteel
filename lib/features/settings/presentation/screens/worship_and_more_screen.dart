import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tarteel/app/theme/app_typography.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/dawn_atmosphere.dart';
import '../../../../core/widgets/tarteel_brand_mark.dart';

/// Tab 4: «عباداتي والمزيد»
/// Organized 2x2 Bento hub for Worship modules, Background Dhikr highlight card,
/// grouped Mushaf reading settings, and visual Theme + Senior Comfort selector.
class WorshipAndMoreScreen extends ConsumerWidget {
  const WorshipAndMoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final settingsCtrl = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            DawnPageHeader(
              title: 'عباداتي والمزيد',
              subtitle: settings.cityNameAr,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.s12),
                  // ── 1. Circular Quick-Worship Actions Row ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      DawnCircularAction(
                        icon: Icons.explore_outlined,
                        label: 'المواقيت',
                        onTap: () => context.push('/prayer-qibla'),
                      ),
                      DawnCircularAction(
                        icon: Icons.calendar_month_outlined,
                        label: 'الختمة',
                        onTap: () => context.push('/khatmah-fasting'),
                      ),
                      DawnCircularAction(
                        icon: Icons.podcasts_rounded,
                        label: 'الإذاعة',
                        onTap: () => context.push('/radio'),
                      ),
                      DawnCircularAction(
                        icon: Icons.volunteer_activism_outlined,
                        label: 'مساحتي',
                        onTap: () => context.push('/sanctuary'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s24),

                  // ── 2. Grouped Audio, Learning & Dhikr Tools ──
                  CalmSectionGroup(
                    dividerIndent: 72,
                    children: [
                      _groupedFeatureRow(
                        context,
                        title: 'الأذكار الصوتية في الخلفية',
                        subtitle: settings.floatingDhikrEnabled
                            ? '${ArabicNormalizer.toArabicDigits(settings.enabledBackgroundDhikrIndices.length)} أذكار وآيات مختارة بصوت الشيخ'
                            : 'تحديد الأذكار، معدل التكرار، وسماع صوت الشيخ',
                        icon: Icons.record_voice_over_rounded,
                        tint: c.accent,
                        bgTint: c.accentSoft,
                        badgeText: settings.floatingDhikrEnabled
                            ? 'كل ${ArabicNormalizer.toArabicDigits(settings.floatingDhikrIntervalMinutes)} د'
                            : 'متوقف',
                        badgeActive: settings.floatingDhikrEnabled,
                        onTap: () => context.push('/background-dhikr'),
                      ),
                      _groupedFeatureRow(
                        context,
                        title: 'مكتبة القراء والمصحف الصوتي',
                        subtitle: '٢٠ قارئاً • المصحف كاملاً وتحميل السور',
                        icon: Icons.mic_rounded,
                        tint: c.accent,
                        bgTint: c.accentSoft,
                        onTap: () => context.push('/reciters'),
                      ),
                      _groupedFeatureRow(
                        context,
                        title: 'معلم الأطفال • كلمة بكلمة',
                        subtitle: 'اضغط على أي كلمة في الآية ليقرأها الشيخ',
                        icon: Icons.child_care_rounded,
                        tint: c.gold,
                        bgTint: c.goldSoft,
                        onTap: () => context.push('/kids-quran'),
                      ),
                      _groupedFeatureRow(
                        context,
                        title: 'الخريطة الذهنية للقرآن',
                        subtitle: 'تدرّج مرئي ملون ومرقّم لفهم وحفظ السور',
                        icon: Icons.account_tree_rounded,
                        tint: c.accent,
                        bgTint: c.accentSoft,
                        onTap: () => context.push('/kids-mind-map'),
                      ),
                    ],
                  ),

                  // ── 3. Quran Reading & Mushaf Customization ──
                  _sectionHeader(context, 'القراءة والمصحف'),
                  CalmCard(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    showShadow: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'طريقة العرض',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          settings.readingMode.descriptionAr,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 40,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: QuranReadingMode.values.map((mode) {
                              final selected = settings.readingMode == mode;
                              return Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 8,
                                ),
                                child: ChoiceChip(
                                  label: Text(mode.labelAr),
                                  selected: selected,
                                  selectedColor: c.accentSoft,
                                  onSelected: (_) {
                                    HapticFeedback.selectionClick();
                                    settingsCtrl.setReadingMode(mode);
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        Divider(color: c.borderSubtle, height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'خط المصحف وحجمه',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: c.goldSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                ArabicNormalizer.toArabicDigits(
                                  settings.quranFontSize.round(),
                                ),
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: c.gold,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 40,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: QuranFontFamily.values.map((f) {
                              final selected = settings.quranFontFamily == f;
                              return Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 8,
                                ),
                                child: ChoiceChip(
                                  label: Text(f.labelAr),
                                  selected: selected,
                                  selectedColor: c.goldSoft,
                                  onSelected: (_) {
                                    HapticFeedback.selectionClick();
                                    settingsCtrl.setQuranFontFamily(f);
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: c.surfaceElevated,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: c.gold.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            settings.quranFontFamily ==
                                    QuranFontFamily.kfgqpcHafs
                                ? 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ  ١'
                                : 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝١',
                            textAlign: TextAlign.center,
                            style: AppTypography.quranTextStyle(
                              c,
                              fontSize: settings.quranFontSize,
                              isSeniorMode: settings.isSeniorMode,
                              fontFamily: settings.quranFontFamily.fontFamily,
                            ),
                          ),
                        ),
                        SmoothDawnSlider(
                          value: settings.quranFontSize,
                          min: 18,
                          max: 42,
                          onCommitted: settingsCtrl.setQuranFontSize,
                        ),
                        Divider(color: c.borderSubtle, height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('التجويد الملوّن الهادئ'),
                          value: settings.showTajweedColors,
                          onChanged: settingsCtrl.toggleTajweedColors,
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('إظهار محور السورة داخل المصحف'),
                          subtitle: const Text(
                            'إخفاؤها يجعل المصحف مطابقاً للطبعة الورقية',
                          ),
                          value: settings.showSurahThemeBanner,
                          onChanged: settingsCtrl.toggleSurahThemeBanner,
                        ),
                      ],
                    ),
                  ),

                  // ── 4. Appearance & Comfort ──
                  _sectionHeader(context, 'المظهر والراحة البصرية'),
                  CalmCard(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    showShadow: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: TarteelThemePreset.values.map((preset) {
                            final selected = settings.themePreset == preset;
                            final swatchColor = switch (preset) {
                              TarteelThemePreset.warmCream => const Color(
                                0xFFF6EFE2,
                              ),
                              TarteelThemePreset.deepOled => const Color(
                                0xFF141C2B,
                              ),
                              TarteelThemePreset.emeraldNight => const Color(
                                0xFF0E2924,
                              ),
                              TarteelThemePreset.sepiaPaper => const Color(
                                0xFFEDE2CC,
                              ),
                            };
                            final dotAccent = switch (preset) {
                              TarteelThemePreset.warmCream => const Color(
                                0xFF9E7036,
                              ),
                              TarteelThemePreset.deepOled => const Color(
                                0xFFD6B17A,
                              ),
                              TarteelThemePreset.emeraldNight => const Color(
                                0xFF7FA898,
                              ),
                              TarteelThemePreset.sepiaPaper => const Color(
                                0xFF8C6239,
                              ),
                            };
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsetsDirectional.only(
                                  end: preset == TarteelThemePreset.values.last
                                      ? 0
                                      : 8,
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    settingsCtrl.setThemePreset(preset);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                      horizontal: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? c.accentSoft
                                          : c.surfaceElevated,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selected
                                            ? c.accent
                                            : c.borderSubtle,
                                        width: selected ? 1.5 : 1.0,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          width: 28,
                                          height: 28,
                                          decoration: BoxDecoration(
                                            color: swatchColor,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: dotAccent,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          preset.labelAr,
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                fontWeight: selected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: selected
                                                    ? c.accent
                                                    : c.textPrimary,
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
                        Divider(color: c.borderSubtle, height: 22),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: c.goldSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.accessibility_new_rounded,
                              color: c.gold,
                              size: 20,
                            ),
                          ),
                          title: const Text('وضع كبار السن'),
                          subtitle: const Text(
                            'خطوط أكبر وتباين أوضح للوالدين وكبار السن',
                          ),
                          value: settings.isSeniorMode,
                          onChanged: settingsCtrl.toggleSeniorMode,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.s24),

                  // ── 5. About Tarteel Footer ──
                  CalmCard(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    showShadow: false,
                    onTap: () => context.push('/onboarding'),
                    child: Row(
                      children: [
                        const TarteelBrandMark(size: 42),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ترتيل • Tarteel (٢٠٢٦)',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'خالي من الإعلانات • يعمل بدون إنترنت • اضغط لإعادة الجولة',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: c.textSecondary,
                        ),
                      ],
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

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.s24,
        bottom: AppSpacing.s12,
      ),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  Widget _groupedFeatureRow(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color tint,
    required Color bgTint,
    required VoidCallback onTap,
    String? badgeText,
    bool badgeActive = false,
  }) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: 14,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: bgTint,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: tint, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      if (badgeText != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeActive
                                ? c.accentSoft
                                : c.surfaceElevated,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badgeText,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: badgeActive
                                      ? c.accent
                                      : c.textSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}
