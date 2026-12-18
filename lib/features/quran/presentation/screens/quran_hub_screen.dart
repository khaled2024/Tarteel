import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/database/models/content_models.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/share_card_sheet.dart';

/// Tab 2: «القرآن الكريم»
/// Houses 4 calm sections: Surahs | Juz | Thematic Quran | Bookmarks & Reflections.
class QuranHubScreen extends ConsumerStatefulWidget {
  const QuranHubScreen({super.key});

  @override
  ConsumerState<QuranHubScreen> createState() => _QuranHubScreenState();
}

class _QuranHubScreenState extends ConsumerState<QuranHubScreen> {
  int _segment = 0; // 0: Surahs, 1: Juz, 2: Topics, 3: Saved & Reflections

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    ref.watch(userDataRevisionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('القرآن الكريم'),
        actions: [
          IconButton(
            tooltip: 'مكتبة القراء والمصحف الصوتي',
            onPressed: () => context.push('/reciters'),
            icon: Icon(Icons.headphones_rounded, color: c.accent),
          ),
          IconButton(
            tooltip: 'انتقال مباشر لصفحة',
            onPressed: () => _showQuickPageJumpDialog(context),
            icon: const Icon(Icons.pin_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search & Resume Strip
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s24,
                AppSpacing.s8,
                AppSpacing.s24,
                AppSpacing.s12,
              ),
              child: InkWell(
                onTap: () => context.push('/quran/search'),
                borderRadius: BorderRadius.circular(AppSpacing.innerRadius),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s16,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.innerRadius),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, color: c.accent, size: 20),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: Text(
                          'ابحث عن آية بدون تشكيل، أو سورة، أو رقم صفحة...',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Prominent Reciters & Full-Quran Audio Library Entry
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s24,
                0,
                AppSpacing.s24,
                AppSpacing.s12,
              ),
              child: CalmCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: 12,
                ),
                borderColor: c.gold.withValues(alpha: 0.4),
                onTap: () => context.push('/reciters'),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: c.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.headphones_rounded,
                        color: c.accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'مكتبة القراء والمصحف الصوتي',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '٢٠ قارئاً • الاستماع وتحميل السور أو المصحف كاملاً',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: c.goldSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'تصفح',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: c.gold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 4-Way Calm Segmented Control
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
              child: CalmSegmentedControl(
                labels: const ['السور', 'الأجزاء', 'الموضوعات', 'المحفوظات'],
                selectedIndex: _segment,
                onChanged: (idx) => setState(() => _segment = idx),
              ),
            ),
            const SizedBox(height: AppSpacing.s12),

            Expanded(
              child: switch (_segment) {
                0 => _buildSurahList(context, settings, c),
                1 => _buildJuzList(context, c),
                2 => _buildTopicsList(context, c),
                _ => _buildBookmarksAndJournal(context, c),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSurahList(
    BuildContext context,
    AppSettingsState settings,
    TarteelPalette c,
  ) {
    final surahs = ref.read(contentDatabaseProvider).getAllSurahs();
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: AppSpacing.s24),
      itemCount: surahs.length,
      separatorBuilder: (_, _) => Divider(
        height: 1,
        thickness: 1,
        indent: 76,
        endIndent: AppSpacing.s24,
        color: c.borderSubtle,
      ),
      itemBuilder: (context, idx) {
        final s = surahs[idx];
        final isLastRead = s.id == settings.lastReadSurahId;
        return Material(
          color: isLastRead
              ? c.goldSoft.withValues(alpha: 0.45)
              : Colors.transparent,
          child: InkWell(
            onTap: () =>
                context.push('/quran/read?surah=${s.id}&page=${s.startPage}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s24,
                vertical: 14,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isLastRead ? c.goldSoft : c.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      ArabicNormalizer.toArabicDigits(s.id),
                      style: TextStyle(
                        fontFamily: AppTypography.uiFont,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: isLastRead ? c.gold : c.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'سورة ${s.nameAr}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${s.revelationType} • ${ArabicNormalizer.toArabicDigits(s.ayahCount)} آية',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.coreThemeSummary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'ص ${ArabicNormalizer.toArabicDigits(s.startPage)}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: isLastRead ? c.gold : c.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildJuzList(BuildContext context, TarteelPalette c) {
    final juzList = ref.read(contentDatabaseProvider).getJuzIndex();
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: AppSpacing.s24),
      itemCount: juzList.length,
      separatorBuilder: (_, _) => Divider(
        height: 1,
        thickness: 1,
        indent: 76,
        endIndent: AppSpacing.s24,
        color: c.borderSubtle,
      ),
      itemBuilder: (context, idx) {
        final j = juzList[idx];
        return InkWell(
          onTap: () => context.push(
            '/quran/read?surah=${j.surahId}&page=${j.page}&ayah=${j.ayahNumber}',
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s24,
              vertical: 14,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: c.goldSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    ArabicNormalizer.toArabicDigits(j.juz),
                    style: TextStyle(
                      fontFamily: AppTypography.uiFont,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: c.gold,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الجزء ${ArabicNormalizer.toArabicDigits(j.juz)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'يبدأ من سورة ${j.surahName} • الآية ${ArabicNormalizer.toArabicDigits(j.ayahNumber)}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                Text(
                  'ص ${ArabicNormalizer.toArabicDigits(j.page)}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: c.accent,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopicsList(BuildContext context, TarteelPalette c) {
    final contentDb = ref.read(contentDatabaseProvider);
    final topics = contentDb.getQuranTopics();
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s24,
        AppSpacing.s8,
        AppSpacing.s24,
        AppSpacing.s24,
      ),
      itemCount: topics.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final t = topics[idx];
        return CalmCard(
          padding: const EdgeInsets.all(AppSpacing.s24),
          onTap: () => _showTopicAyahsSheet(context, t),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.spa_rounded, color: c.accent),
              ),
              const SizedBox(width: AppSpacing.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.subtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: c.goldSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${ArabicNormalizer.toArabicDigits(t.ayahCount)} آيات',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: c.gold,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showTopicAyahsSheet(BuildContext context, QuranTopicEntity topic) {
    final ayahs = ref.read(contentDatabaseProvider).getAyahsForTopic(topic.id);
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.82,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) {
            return ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s24,
                AppSpacing.s8,
                AppSpacing.s24,
                AppSpacing.s24,
              ),
              children: [
                Text(
                  topic.title,
                  style: Theme.of(ctx).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  topic.subtitle,
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.s16),
                ...ayahs.map((a) {
                  final refStr =
                      'سورة ${a.surahNameAr ?? ''} • آية ${ArabicNormalizer.toArabicDigits(a.ayahNumber)}';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: CalmCard(
                      padding: const EdgeInsets.all(AppSpacing.s16),
                      onTap: () {
                        Navigator.pop(ctx);
                        context.push(
                          '/quran/read?surah=${a.surahId}&page=${a.pageNumber}&ayah=${a.ayahNumber}',
                        );
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Text(
                                refStr,
                                style: Theme.of(ctx)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(color: c.gold),
                              ),
                              const Spacer(),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  ShareCardSheet.show(
                                    ctx,
                                    headerLabel: topic.title,
                                    mainArabicText: '﴿${a.textUthmani}﴾',
                                    sourceLabel: refStr,
                                    reflectionOrTranslation: a.tafsirMuyassar,
                                  );
                                },
                                icon: const Icon(
                                  Icons.ios_share_rounded,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '﴿${a.textUthmani}﴾',
                            style:
                                AppTypography.quranTextStyle(c, fontSize: 23),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            a.tafsirMuyassar,
                            style: Theme.of(ctx).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildBookmarksAndJournal(BuildContext context, TarteelPalette c) {
    final userDb = ref.read(userDatabaseProvider);
    final ribbon = userDb.getRibbonBookmark();
    final bookmarks = userDb.getSavedBookmarks();
    final reflections = userDb.getReflections();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s24,
        AppSpacing.s8,
        AppSpacing.s24,
        AppSpacing.s24,
      ),
      children: [
        if (ribbon != null) ...[
          CalmCard(
            padding: const EdgeInsets.all(AppSpacing.s16),
            borderColor: c.gold.withValues(alpha: 0.5),
            onTap: () => context.push(
              '/quran/read?surah=${ribbon.surahId}&page=${ribbon.pageNumber}&ayah=${ribbon.ayahNumber}',
            ),
            child: Row(
              children: [
                Icon(Icons.bookmark_rounded, color: c.gold, size: 28),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'شريط العلامة الورقي',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: c.gold,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        ribbon.label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
                Text(
                  'ص ${ArabicNormalizer.toArabicDigits(ribbon.pageNumber)}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
        ],
        Text(
          'دفتر التدبر والخواطر (${ArabicNormalizer.toArabicDigits(reflections.length)})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.s12),
        if (reflections.isEmpty)
          CalmCard(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Text(
              'اضغط على أي آية أثناء قراءة المصحف لتدوين خاطرتك الشخصية والعودة إليها هنا في أي وقت.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          ...reflections.map((r) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CalmCard(
                padding: const EdgeInsets.all(AppSpacing.s16),
                onTap: () => context.push(
                  '/quran/read?surah=${r.surahId}&ayah=${r.ayahNumber}',
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'سورة ${r.surahNameAr} • آية ${ArabicNormalizer.toArabicDigits(r.ayahNumber)}',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(color: c.accent),
                        ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            userDb.deleteReflection(r.id);
                            ref.read(userDataRevisionProvider.notifier).bump();
                          },
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '﴿${r.ayahSnippet}﴾',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: c.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        r.noteText,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: AppSpacing.s24),
        Text(
          'الآيات المحفوظة (${ArabicNormalizer.toArabicDigits(bookmarks.length)})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.s12),
        if (bookmarks.isEmpty)
          CalmCard(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Text(
              'لا توجد آيات محفوظة بعد — اضغط على أي آية داخل القارئ لحفظها للرجوع السريع.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          ...bookmarks.map((b) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CalmCard(
                padding: const EdgeInsets.all(AppSpacing.s16),
                onTap: () => context.push(
                  '/quran/read?surah=${b.surahId}&page=${b.pageNumber}&ayah=${b.ayahNumber}',
                ),
                child: Row(
                  children: [
                    Icon(Icons.star_rounded, color: c.gold),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        b.label,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        userDb.deleteBookmark(b.id);
                        ref.read(userDataRevisionProvider.notifier).bump();
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  void _showQuickPageJumpDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('الانتقال المباشر لصفحة'),
          content: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'أدخل رقم الصفحة (١ - ٦٠٤)',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                final normalized = ArabicNormalizer.normalizeDigits(ctrl.text);
                final page = int.tryParse(normalized.trim());
                if (page != null && page >= 1 && page <= 604) {
                  Navigator.pop(ctx);
                  context.push('/quran/read?page=$page');
                }
              },
              child: const Text('انتقال'),
            ),
          ],
        );
      },
    );
  }
}
