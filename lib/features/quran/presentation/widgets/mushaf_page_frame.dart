import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/models/content_models.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';

/// Authentic printed Madinah Mushaf page frame:
/// - Subtle book-spine shadow alternating by odd/even page
/// - Ornate double-line Islamic border with corner medallions
/// - Top running margin (Surah name + Juz) & bottom page number medallion
/// - Calligraphic Surah title cartouche & Basmalah
/// - Continuous justified verse flow with authentic KFGQPC Hafs verse rosettes
class MushafPageView extends StatefulWidget {
  final int pageNumber;
  final List<AyahEntity> ayahs;
  final Map<int, SurahEntity> surahLookup;
  final AppSettingsState settings;
  final int? highlightedAyahId;
  final int? recitingAyahId;
  final ValueChanged<AyahEntity> onAyahTap;
  final ValueChanged<SurahEntity> onSurahInfoTap;
  final ScrollController? scrollController;
  final bool chromeVisible;
  final bool isEmbeddedInVerticalList;

  const MushafPageView({
    super.key,
    required this.pageNumber,
    required this.ayahs,
    required this.surahLookup,
    required this.settings,
    required this.highlightedAyahId,
    required this.recitingAyahId,
    required this.onAyahTap,
    required this.onSurahInfoTap,
    this.scrollController,
    this.chromeVisible = false,
    this.isEmbeddedInVerticalList = false,
  });

  @override
  State<MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends State<MushafPageView> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  void _clearRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();
    final c = context.colors;
    final ayahs = widget.ayahs;
    if (ayahs.isEmpty) return const SizedBox.shrink();

    final firstSurah = widget.surahLookup[ayahs.first.surahId];
    final juzNum = ayahs.first.juzNumber;
    final isOpeningSpread = widget.pageNumber == 1 || widget.pageNumber == 2;
    final isOddPage = widget.pageNumber.isOdd;

    // Group contiguous ayahs by surah so each new Surah gets its authentic cartouche
    final segments = <_SurahSegment>[];
    for (final a in ayahs) {
      if (segments.isEmpty || segments.last.surahId != a.surahId) {
        segments.add(
          _SurahSegment(
            surahId: a.surahId,
            startsSurah: a.ayahNumber == 1,
            ayahs: [a],
          ),
        );
      } else {
        segments.last.ayahs.add(a);
      }
    }

    // Subtle paper tint tailored to the active theme
    final paperColor = switch (widget.settings.themePreset) {
      TarteelThemePreset.warmCream => const Color(0xFFFCF8EE),
      TarteelThemePreset.sepiaPaper => const Color(0xFFF6EBD5),
      TarteelThemePreset.deepOled => const Color(0xFF141C2B),
      TarteelThemePreset.emeraldNight => const Color(0xFF0A1613),
    };

    final frameGold = c.gold.withValues(alpha: c.isDark ? 0.58 : 0.65);

    Widget buildPageCard({double? minHeight}) {
      Widget card = Container(
        decoration: BoxDecoration(
          color: paperColor,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: c.shadowColor,
              blurRadius: 18,
              offset: Offset(isOddPage ? -4 : 4, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            children: [
              // Subtle printed-book spine shading on inner binding edge
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: isOddPage
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        end: isOddPage
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        stops: const [0.0, 0.06, 0.94, 1.0],
                        colors: [
                          Colors.black
                              .withValues(alpha: c.isDark ? 0.25 : 0.065),
                          Colors.transparent,
                          Colors.transparent,
                          Colors.black
                              .withValues(alpha: c.isDark ? 0.12 : 0.025),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Double Islamic Mushaf page border with corner medallions
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _MushafBorderPainter(
                      borderColor: frameGold,
                      accentColor: c.accent.withValues(
                        alpha: c.isDark ? 0.45 : 0.35,
                      ),
                      isOpeningSpread: isOpeningSpread,
                    ),
                  ),
                ),
              ),

              // Page content
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isOpeningSpread ? 26 : 20,
                  18,
                  isOpeningSpread ? 26 : 20,
                  18,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top running Mushaf header
                    _buildRunningHeader(
                      context,
                      surahName: firstSurah?.nameAr ?? '',
                      juzNumber: juzNum,
                      c: c,
                    ),

                    // Core Quranic body
                    Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: isOpeningSpread ? 24 : 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final seg in segments) ...[
                            if (seg.startsSurah &&
                                widget.surahLookup[seg.surahId] != null)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 6,
                                  bottom: 10,
                                ),
                                child: MushafSurahCartouche(
                                  surah: widget.surahLookup[seg.surahId]!,
                                  showThemeInline:
                                      widget.settings.showSurahThemeBanner,
                                  onInfoTap: () => widget.onSurahInfoTap(
                                    widget.surahLookup[seg.surahId]!,
                                  ),
                                ),
                              ),
                            _buildContinuousAyahParagraph(
                              context,
                              ayahs: seg.ayahs,
                              isOpeningSpread: isOpeningSpread,
                              c: c,
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Bottom ornate page number medallion
                    _buildPageNumberFooter(
                      context,
                      pageNumber: widget.pageNumber,
                      c: c,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

      if (minHeight != null) {
        card = ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: card,
        );
      }
      return card;
    }

    if (widget.isEmbeddedInVerticalList) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        child: buildPageCard(),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          controller: widget.scrollController,
          padding: EdgeInsets.fromLTRB(
            12,
            widget.chromeVisible ? 68 : 12,
            12,
            widget.chromeVisible ? 82 : 16,
          ),
          child: buildPageCard(
            minHeight: (constraints.maxHeight -
                    (widget.chromeVisible ? 150 : 28))
                .clamp(420.0, 2000.0),
          ),
        );
      },
    );
  }

  Widget _buildRunningHeader(
    BuildContext context, {
    required String surahName,
    required int juzNumber,
    required TarteelPalette c,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'سورة $surahName',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTypography.quranFont,
                fontSize: 15,
                color: c.gold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'الجزء ${ArabicNormalizer.toArabicDigits(juzNumber)}',
            style: TextStyle(
              fontFamily: AppTypography.quranFont,
              fontSize: 15,
              color: c.gold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContinuousAyahParagraph(
    BuildContext context, {
    required List<AyahEntity> ayahs,
    required bool isOpeningSpread,
    required TarteelPalette c,
  }) {
    final fontChoice = widget.settings.quranFontFamily;
    final useHafsGlyphs = fontChoice == QuranFontFamily.kfgqpcHafs;
    final baseStyle = AppTypography.quranTextStyle(
      c,
      fontSize: isOpeningSpread
          ? (widget.settings.quranFontSize + 2).clamp(22, 42)
          : widget.settings.quranFontSize,
      isSeniorMode: widget.settings.isSeniorMode,
      fontFamily: fontChoice.fontFamily,
      height: isOpeningSpread ? 2.2 : (useHafsGlyphs ? 1.95 : 2.15),
    );

    final spans = <InlineSpan>[];

    for (var i = 0; i < ayahs.length; i++) {
      final ayah = ayahs[i];
      final isReciting = widget.recitingAyahId == ayah.id;
      final isHighlighted = widget.highlightedAyahId == ayah.id;

      final recognizer = TapGestureRecognizer()
        ..onTap = () => widget.onAyahTap(ayah);
      _recognizers.add(recognizer);

      final bgColor = isReciting
          ? c.gold.withValues(alpha: 0.24)
          : (isHighlighted ? c.accent.withValues(alpha: 0.14) : null);

      if (useHafsGlyphs) {
        // Official KFGQPC Hafs text ends with NBSP + Arabic-Indic digits which
        // KFGQPCHafs.ttf automatically renders as authentic printed Mushaf rosettes!
        final fullText = ayah.mushafText;
        final markerMatch = RegExp(r'[\u00A0\s]*[٠-٩]+$').firstMatch(fullText);

        if (markerMatch != null) {
          final bodyPart = fullText.substring(0, markerMatch.start);
          final markerPart = fullText.substring(markerMatch.start);

          spans.addAll(
            _buildStyledBodySpans(
              bodyPart,
              baseStyle: baseStyle.copyWith(backgroundColor: bgColor),
              recognizer: recognizer,
              showTajweed: widget.settings.showTajweedColors,
              c: c,
            ),
          );
          spans.add(
            TextSpan(
              text: '$markerPart ',
              style: baseStyle.copyWith(
                color: c.gold,
                backgroundColor: bgColor,
              ),
              recognizer: recognizer,
            ),
          );
        } else {
          spans.addAll(
            _buildStyledBodySpans(
              '$fullText ',
              baseStyle: baseStyle.copyWith(backgroundColor: bgColor),
              recognizer: recognizer,
              showTajweed: widget.settings.showTajweedColors,
              c: c,
            ),
          );
        }
      } else {
        spans.addAll(
          _buildStyledBodySpans(
            ayah.textUthmani,
            baseStyle: baseStyle.copyWith(backgroundColor: bgColor),
            recognizer: recognizer,
            showTajweed: widget.settings.showTajweedColors,
            c: c,
          ),
        );
        spans.add(
          TextSpan(
            text:
                ' \u06DD${ArabicNormalizer.toArabicDigits(ayah.ayahNumber)} ',
            style: baseStyle.copyWith(
              color: c.gold,
              fontSize: baseStyle.fontSize! * 0.9,
              backgroundColor: bgColor,
            ),
            recognizer: recognizer,
          ),
        );
      }

      if (ayah.hasSajdah) {
        spans.add(
          TextSpan(
            text: '۩ ',
            style: baseStyle.copyWith(color: c.gold),
            recognizer: recognizer,
          ),
        );
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: RichText(
        textAlign: isOpeningSpread ? TextAlign.center : TextAlign.justify,
        textDirection: TextDirection.rtl,
        textScaler: MediaQuery.textScalerOf(context),
        text: TextSpan(style: baseStyle, children: spans),
      ),
    );
  }

  List<InlineSpan> _buildStyledBodySpans(
    String text, {
    required TextStyle baseStyle,
    required TapGestureRecognizer recognizer,
    required bool showTajweed,
    required TarteelPalette c,
  }) {
    if (!showTajweed) {
      return [
        TextSpan(text: text, style: baseStyle, recognizer: recognizer),
      ];
    }

    final words = text.split(' ');
    final result = <InlineSpan>[];
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      final tint = _tajweedColor(w, c);
      result.add(
        TextSpan(
          text: i == words.length - 1 ? w : '$w ',
          style: tint != null ? baseStyle.copyWith(color: tint) : baseStyle,
          recognizer: recognizer,
        ),
      );
    }
    return result;
  }

  Color? _tajweedColor(String word, TarteelPalette c) {
    if (word.contains('نّ') || word.contains('مّ')) return c.tajweedGhunnah;
    if (word.contains('ٓ') || word.contains('آ')) return c.tajweedMadd;
    if (RegExp(r'[قطبجد][\u0652\u06E1]').hasMatch(word)) {
      return c.tajweedQalqalah;
    }
    if (RegExp(r'[\u064B\u064C\u064D\u08F0\u08F1\u08F2]').hasMatch(word)) {
      return c.tajweedIkhfaa;
    }
    return null;
  }

  Widget _buildPageNumberFooter(
    BuildContext context, {
    required int pageNumber,
    required TarteelPalette c,
  }) {
    final lineColor = c.gold.withValues(alpha: 0.35);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(child: Container(height: 1, color: lineColor)),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: c.goldSoft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: c.gold.withValues(alpha: 0.45)),
            ),
            child: Text(
              ArabicNormalizer.toArabicDigits(pageNumber),
              textAlign: TextAlign.center,
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToFirstAscent: false,
                applyHeightToLastDescent: false,
              ),
              style: TextStyle(
                fontFamily: AppTypography.uiFont,
                fontSize: 13.5,
                height: 1.0,
                fontWeight: FontWeight.w700,
                color: c.gold,
              ),
            ),
          ),
          Expanded(child: Container(height: 1, color: lineColor)),
        ],
      ),
    );
  }
}

class _SurahSegment {
  final int surahId;
  final bool startsSurah;
  final List<AyahEntity> ayahs;

  _SurahSegment({
    required this.surahId,
    required this.startsSurah,
    required this.ayahs,
  });
}

/// Traditional illuminated Surah title cartouche (إطار اسم السورة في المصحف) + Basmalah.
class MushafSurahCartouche extends StatelessWidget {
  final SurahEntity surah;
  final bool showThemeInline;
  final VoidCallback? onInfoTap;

  const MushafSurahCartouche({
    super.key,
    required this.surah,
    this.showThemeInline = false,
    this.onInfoTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      children: [
        GestureDetector(
          onTap: onInfoTap,
          child: SizedBox(
            height: 52,
            width: double.infinity,
            child: CustomPaint(
              painter: _SurahCartouchePainter(
                fillColor: c.goldSoft,
                borderColor: c.gold.withValues(alpha: 0.72),
                accentColor: c.accent.withValues(alpha: 0.45),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      surah.revelationType,
                      textHeightBehavior: const TextHeightBehavior(
                        applyHeightToFirstAscent: false,
                        applyHeightToLastDescent: false,
                      ),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: c.gold,
                            fontSize: 11.5,
                            height: 1.0,
                          ),
                    ),
                    Text(
                      'سورة ${surah.nameAr}',
                      textHeightBehavior: const TextHeightBehavior(
                        applyHeightToFirstAscent: false,
                        applyHeightToLastDescent: false,
                      ),
                      style: TextStyle(
                        fontFamily: 'ScheherazadeNew',
                        fontSize: 21,
                        height: 1.05,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      '${ArabicNormalizer.toArabicDigits(surah.ayahCount)} آية',
                      textHeightBehavior: const TextHeightBehavior(
                        applyHeightToFirstAscent: false,
                        applyHeightToLastDescent: false,
                      ),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: c.gold,
                            fontSize: 11.5,
                            height: 1.0,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (showThemeInline) ...[
          const SizedBox(height: 8),
          Text(
            surah.coreThemeSummary,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 12.5,
                  color: c.textSecondary,
                ),
          ),
        ],
        if (surah.id != 1 && surah.id != 9) ...[
          const SizedBox(height: 10),
          Text(
            'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'KFGQPCHafs',
              fontSize: 23,
              height: 1.6,
              color: c.textPrimary,
            ),
          ),
        ],
      ],
    );
  }
}

/// Draws a delicate double Islamic page frame with corner diamond medallions.
class _MushafBorderPainter extends CustomPainter {
  final Color borderColor;
  final Color accentColor;
  final bool isOpeningSpread;

  const _MushafBorderPainter({
    required this.borderColor,
    required this.accentColor,
    required this.isOpeningSpread,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final outerPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isOpeningSpread ? 1.8 : 1.2;

    final innerPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    const m1 = 7.0;
    final m2 = isOpeningSpread ? 14.0 : 11.5;

    final outerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(m1, m1, size.width - m1 * 2, size.height - m1 * 2),
      const Radius.circular(10),
    );
    final innerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(m2, m2, size.width - m2 * 2, size.height - m2 * 2),
      const Radius.circular(7),
    );

    canvas.drawRRect(outerRect, outerPaint);
    canvas.drawRRect(innerRect, innerPaint);

    // Subtle corner rosettes
    final cornerFill = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    final corners = [
      Offset(m2 + 4, m2 + 4),
      Offset(size.width - m2 - 4, m2 + 4),
      Offset(m2 + 4, size.height - m2 - 4),
      Offset(size.width - m2 - 4, size.height - m2 - 4),
    ];

    for (final pt in corners) {
      final diamond = Path()
        ..moveTo(pt.dx, pt.dy - 4)
        ..lineTo(pt.dx + 4, pt.dy)
        ..lineTo(pt.dx, pt.dy + 4)
        ..lineTo(pt.dx - 4, pt.dy)
        ..close();
      canvas.drawPath(diamond, cornerFill);
      canvas.drawPath(diamond, innerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MushafBorderPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor ||
      oldDelegate.isOpeningSpread != isOpeningSpread;
}

/// Draws a classic Madinah Mushaf Surah title cartouche with pointed side finials.
class _SurahCartouchePainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;
  final Color accentColor;

  const _SurahCartouchePainter({
    required this.fillColor,
    required this.borderColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h / 2;

    final path = Path()
      ..moveTo(16, 4)
      ..lineTo(w - 16, 4)
      ..quadraticBezierTo(w - 6, 4, w - 2, cy)
      ..quadraticBezierTo(w - 6, h - 4, w - 16, h - 4)
      ..lineTo(16, h - 4)
      ..quadraticBezierTo(6, h - 4, 2, cy)
      ..quadraticBezierTo(6, 4, 16, 4)
      ..close();

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final innerLinePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);

    final innerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(12, 8, w - 24, h - 16),
      const Radius.circular(14),
    );
    canvas.drawRRect(innerRect, innerLinePaint);

    // Side diamond ornaments
    for (final x in [12.0, w - 12.0]) {
      final d = Path()
        ..moveTo(x, cy - 4.5)
        ..lineTo(x + 4.5, cy)
        ..lineTo(x, cy + 4.5)
        ..lineTo(x - 4.5, cy)
        ..close();
      canvas.drawPath(d, Paint()..color = borderColor);
    }
  }

  @override
  bool shouldRepaint(covariant _SurahCartouchePainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor;
}
