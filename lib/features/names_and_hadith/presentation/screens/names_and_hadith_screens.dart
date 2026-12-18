import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/share_card_sheet.dart';
import '../../../../core/widgets/verified_source_badge.dart';

/// 99 Names of Allah & How to Pray With Each Name (أسماء الله الحسنى وكيف تدعو بها).
class NamesOfAllahScreen extends ConsumerStatefulWidget {
  const NamesOfAllahScreen({super.key});

  @override
  ConsumerState<NamesOfAllahScreen> createState() => _NamesOfAllahScreenState();
}

class _NamesOfAllahScreenState extends ConsumerState<NamesOfAllahScreen> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final allNames = ref.watch(contentDatabaseProvider).getNamesOfAllah();
    final cleanFilter = ArabicNormalizer.normalize(_filter);
    final filtered = cleanFilter.isEmpty
        ? allNames
        : allNames
              .where(
                (n) =>
                    ArabicNormalizer.normalize(n.nameAr).contains(cleanFilter) ||
                    ArabicNormalizer.normalize(n.meaning).contains(cleanFilter),
              )
              .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('أسماء الله الحسنى الـ ٩٩'),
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
                onChanged: (v) => setState(() => _filter = v),
                decoration: InputDecoration(
                  hintText: 'ابحث عن اسم من أسماء الله الحسنى أو معناه...',
                  prefixIcon: Icon(Icons.search_rounded, color: c.gold),
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s24,
                  AppSpacing.s8,
                  AppSpacing.s24,
                  AppSpacing.s24,
                ),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, idx) {
                  final n = filtered[idx];
                  return CalmCard(
                    padding: const EdgeInsets.all(AppSpacing.s24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: c.goldSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                ArabicNormalizer.toArabicDigits(n.id),
                                style: TextStyle(
                                  fontFamily: AppTypography.uiFont,
                                  fontWeight: FontWeight.w700,
                                  color: c.gold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                n.nameAr,
                                style: AppTypography.quranTextStyle(
                                  c,
                                  fontSize: 28,
                                  color: c.accent,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'مشاركة كبطاقة',
                              onPressed: () {
                                ShareCardSheet.show(
                                  context,
                                  headerLabel: 'ولله الأسماء الحسنى فادعوه بها',
                                  mainArabicText: '${n.nameAr}\n\n${n.howToPrayWithIt}',
                                  sourceLabel: 'أسماء الله الحسنى',
                                  reflectionOrTranslation: n.meaning,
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
                        const SizedBox(height: 8),
                        Text(
                          n.meaning,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: c.surfaceElevated,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: c.gold.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'كيف تدعو الله به:',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: c.gold,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                n.howToPrayWithIt,
                                style: AppTypography.dhikrTextStyle(
                                  c,
                                  fontSize: 19,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Authentic 40 Nawawi & Daily Spiritual Hadiths Screen.
class HadithCollectionScreen extends ConsumerWidget {
  const HadithCollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final hadiths = ref.watch(contentDatabaseProvider).getHadiths();

    return Scaffold(
      appBar: AppBar(
        title: const Text('الأربعون النووية وأحاديث السكينة'),
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.s24),
          itemCount: hadiths.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (context, idx) {
            final h = hadiths[idx];
            return CalmCard(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          h.title,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(color: c.accent),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          ShareCardSheet.show(
                            context,
                            headerLabel: h.title,
                            mainArabicText: h.textAr,
                            sourceLabel: h.source,
                            reflectionOrTranslation: h.briefExplanation,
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
                  const SizedBox(height: 12),
                  Text(
                    h.textAr,
                    style: AppTypography.dhikrTextStyle(c, fontSize: 21),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: c.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      h.briefExplanation,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: VerifiedSourceBadge(
                      source: h.source,
                      virtue: h.briefExplanation,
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
