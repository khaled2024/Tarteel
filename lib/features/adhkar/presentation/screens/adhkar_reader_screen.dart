import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/database/models/content_models.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/dawn_atmosphere.dart';
import '../../../../core/widgets/share_card_sheet.dart';
import '../../../../core/widgets/verified_source_badge.dart';

/// Eyes-Free Haptic Adhkar & Guided Ruqyah Reader:
/// - Tap anywhere on the card/thumb-zone to count
/// - Soft haptic feedback on each tap, distinct haptic + smooth auto-advance when target completes
/// - Verified Source Badge + Virtue bottom sheet on every single dhikr
/// - Peak-End celebratory spiritual affirmation card upon finishing the session
class AdhkarReaderScreen extends ConsumerStatefulWidget {
  final String categorySlug;

  const AdhkarReaderScreen({
    super.key,
    required this.categorySlug,
  });

  @override
  ConsumerState<AdhkarReaderScreen> createState() => _AdhkarReaderScreenState();
}

class _AdhkarReaderScreenState extends ConsumerState<AdhkarReaderScreen> {
  final PageController _pageController = PageController();
  late List<AdhkarItemEntity> _items;
  AdhkarCategoryEntity? _category;
  int _currentIndex = 0;
  final Map<int, int> _progressByItem = <int, int>{};
  bool _sessionFinished = false;

  @override
  void initState() {
    super.initState();
    try {
      WakelockPlus.enable();
    } catch (_) {}
    final db = ref.read(contentDatabaseProvider);
    _category = db.getAdhkarCategoryBySlug(widget.categorySlug);
    _items = db.getAdhkarItemsBySlug(widget.categorySlug);
  }

  @override
  void dispose() {
    _pageController.dispose();
    try {
      WakelockPlus.disable();
    } catch (_) {}
    super.dispose();
  }

  void _onTapCount() {
    if (_items.isEmpty || _sessionFinished) return;
    final current = _items[_currentIndex];
    final done = (_progressByItem[current.id] ?? 0) + 1;

    if (done >= current.repeatCount) {
      HapticFeedback.mediumImpact();
      setState(() => _progressByItem[current.id] = current.repeatCount);

      if (_currentIndex < _items.length - 1) {
        Future<void>.delayed(const Duration(milliseconds: 180), () {
          if (!mounted) return;
          _pageController.nextPage(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        });
      } else {
        ref.read(userDatabaseProvider).recordSpiritualActivity(adhkarDelta: 1);
        ref.read(userDataRevisionProvider.notifier).bump();
        setState(() => _sessionFinished = true);
      }
    } else {
      HapticFeedback.lightImpact();
      setState(() => _progressByItem[current.id] = done);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final title = _category?.title ?? 'الأذكار';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            DawnPageHeader(
              title: title,
              showBack: true,
              actions: [
                if (!_sessionFinished && _items.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: c.goldSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${ArabicNormalizer.toArabicDigits(_currentIndex + 1)} / ${ArabicNormalizer.toArabicDigits(_items.length)}',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: c.gold,
                          ),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: _items.isEmpty
                  ? const Center(child: Text('لا توجد أذكار في هذا القسم'))
                  : (_sessionFinished
                        ? _buildSessionCompleted(context, title, c)
                        : _buildActiveReader(context, settings, title, c)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveReader(
    BuildContext context,
    AppSettingsState settings,
    String categoryTitle,
    TarteelPalette c,
  ) {
    final current = _items[_currentIndex];
    final countDone = _progressByItem[current.id] ?? 0;
    final remaining = (current.repeatCount - countDone).clamp(
      0,
      current.repeatCount,
    );
    final overallProgress = ((_currentIndex + (countDone / current.repeatCount)) /
            _items.length)
        .clamp(0.0, 1.0);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: overallProgress,
              minHeight: 6,
              backgroundColor: c.surfaceElevated,
              color: c.accent,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _items.length,
            onPageChanged: (idx) => setState(() => _currentIndex = idx),
            itemBuilder: (context, idx) {
              final item = _items[idx];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _onTapCount,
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
                                  source: item.source,
                                  virtue: item.virtue,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'مشاركة كبطاقة',
                              onPressed: () {
                                ShareCardSheet.show(
                                  context,
                                  headerLabel: categoryTitle,
                                  mainArabicText: item.textAr,
                                  sourceLabel: item.source,
                                  reflectionOrTranslation: item.virtue,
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
                        const SizedBox(height: AppSpacing.s16),
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              child: Text(
                                item.textAr,
                                textAlign: TextAlign.center,
                                style: AppTypography.dhikrTextStyle(
                                  c,
                                  fontSize: 23,
                                  isSeniorMode: settings.isSeniorMode,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (item.virtue.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.s12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: c.surfaceElevated,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              item.virtue,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        // Thumb-Zone Haptic Counter Button
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s24,
            AppSpacing.s16,
            AppSpacing.s24,
            AppSpacing.s24,
          ),
          child: SizedBox(
            width: double.infinity,
            height: settings.isSeniorMode ? 76 : 64,
            child: FilledButton(
              onPressed: _onTapCount,
              style: FilledButton.styleFrom(
                backgroundColor: c.accent,
                foregroundColor: c.onAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.touch_app_rounded, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    current.repeatCount == 1
                        ? 'المس لإتمام الذكر والانتقال'
                        : 'المتبقي: ${ArabicNormalizer.toArabicDigits(remaining)} من ${ArabicNormalizer.toArabicDigits(current.repeatCount)} (المس للعدّ)',
                    style: TextStyle(
                      fontFamily: AppTypography.uiFont,
                      fontSize: settings.isSeniorMode ? 18 : 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSessionCompleted(
    BuildContext context,
    String title,
    TarteelPalette c,
  ) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Column(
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
                    Icons.verified_rounded,
                    color: c.gold,
                    size: 38,
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),
                Text(
                  'تقبّل الله وحفظك بحفظه',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  'أتممت «$title» كاملةً بفضل الله. جعلها الله حصناً وسكينةً لقلبك ونوراً في صحيفتك.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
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
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: const Text('العودة بقلب مطمئن'),
          ),
        ],
      ),
    );
  }
}
