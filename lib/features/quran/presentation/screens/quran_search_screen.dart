import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/database/models/content_models.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';

/// Instant Diacritic-Insensitive FTS5 Quran Search + Direct Page/Ayah Jump.
/// Never shows a blank empty search screen — displays helpful suggestions & popular passages.
class QuranSearchScreen extends ConsumerStatefulWidget {
  const QuranSearchScreen({super.key});

  @override
  ConsumerState<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends ConsumerState<QuranSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  List<AyahEntity> _results = const [];
  List<SurahEntity> _matchingSurahs = const [];
  int _elapsedMicros = 0;

  static const _quickChips = [
    (label: 'آية الكرسي', query: '2:255'),
    (label: 'ألا بذكر الله تطمئن القلوب', query: 'الا بذكر الله تطمئن القلوب'),
    (label: 'فإن مع العسر يسرا', query: 'مع العسر يسرا'),
    (label: 'ربنا آتنا في الدنيا حسنة', query: 'ربنا اتنا في الدنيا حسنه'),
    (label: 'لا تقنطوا من رحمة الله', query: 'لا تقنطوا من رحمه الله'),
    (label: 'صفحة ٣٠٤ (الكهف)', query: '293'),
  ];

  void _runSearch(String q) {
    final contentDb = ref.read(contentDatabaseProvider);
    final trimmed = q.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _results = const [];
        _matchingSurahs = const [];
        _elapsedMicros = 0;
      });
      return;
    }

    final sw = Stopwatch()..start();
    final surahs = contentDb.searchSurahs(trimmed).take(4).toList();
    final ayahs = contentDb.searchQuran(trimmed, limit: 50);
    sw.stop();

    setState(() {
      _matchingSurahs = surahs;
      _results = ayahs;
      _elapsedMicros = sw.elapsedMicroseconds;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasQuery = _controller.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('البحث الفوري والانتقال'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s24,
                AppSpacing.s8,
                AppSpacing.s24,
                AppSpacing.s12,
              ),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: _runSearch,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'ابحث بكلمة بدون تشكيل، أو رقم صفحة (١-٦٠٤)، أو ٢:٢٥٥...',
                  prefixIcon: Icon(Icons.search_rounded, color: c.accent),
                  suffixIcon: hasQuery
                      ? IconButton(
                          onPressed: () {
                            _controller.clear();
                            _runSearch('');
                          },
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: !hasQuery
                  ? _buildSuggestions(context, c)
                  : _buildResults(context, c),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestions(BuildContext context, TarteelPalette c) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.s24),
      children: [
        Text(
          'عمليات بحث وانتقال مقترحة',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.s12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _quickChips.map((chip) {
            return ActionChip(
              avatar: Icon(Icons.north_west_rounded, size: 16, color: c.accent),
              label: Text(chip.label),
              onPressed: () {
                _controller.text = chip.query;
                _runSearch(chip.query);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.s24),
        CalmCard(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.bolt_rounded, color: c.gold),
                  const SizedBox(width: 8),
                  Text(
                    'نصائح البحث الذكي في ترتيل',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '• اكتب أي جزء من الآية بدون تشكيل أو همزات (مثل: الحمد لله رب العالمين).\n'
                '• اكتب رقم الصفحة مباشرة بين ١ و ٦٠٤ للانتقال الفوري.\n'
                '• اكتب رقم السورة والآية مثل ٢:٢٥٥ لفتح آية الكرسي مباشرة.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResults(BuildContext context, TarteelPalette c) {
    final ms = (_elapsedMicros / 1000).toStringAsFixed(1);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s24,
        0,
        AppSpacing.s24,
        AppSpacing.s24,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s12),
          child: Text(
            '${ArabicNormalizer.toArabicDigits(_results.length)} نتيجة آية • خلال ${ArabicNormalizer.toArabicDigits(ms)} مللي ثانية',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: c.gold,
                ),
          ),
        ),
        if (_matchingSurahs.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _matchingSurahs.map((s) {
              return ActionChip(
                avatar: Icon(Icons.menu_book_rounded, size: 16, color: c.accent),
                label: Text(
                  'سورة ${s.nameAr} (ص ${ArabicNormalizer.toArabicDigits(s.startPage)})',
                ),
                onPressed: () {
                  context.push(
                    '/quran/read?surah=${s.id}&page=${s.startPage}',
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.s16),
        ],
        if (_results.isEmpty && _matchingSurahs.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s48),
            child: Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 48,
                  color: c.textSecondary,
                ),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  'لم نعثر على آية مطابقة لهذا النص',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'جرّب كتابة كلمة مفردة من الآية أو رقم الصفحة (١ - ٦٠٤).',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          )
        else
          ..._results.map((ayah) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s12),
              child: CalmCard(
                padding: const EdgeInsets.all(AppSpacing.s16),
                onTap: () {
                  context.push(
                    '/quran/read?surah=${ayah.surahId}&page=${ayah.pageNumber}&ayah=${ayah.ayahNumber}',
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.accentSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'سورة ${ayah.surahNameAr ?? ''} • آية ${ArabicNormalizer.toArabicDigits(ayah.ayahNumber)}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: c.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'ص ${ArabicNormalizer.toArabicDigits(ayah.pageNumber)} • جزء ${ArabicNormalizer.toArabicDigits(ayah.juzNumber)}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    Text(
                      ayah.textUthmani,
                      style: AppTypography.quranTextStyle(c, fontSize: 22),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
