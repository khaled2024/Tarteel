import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import 'tarteel_brand_mark.dart';

/// Aesthetic Share Card Generator (بطاقة المشاركة الراقية).
/// Converts any Ayah, Dua, Dhikr, or Hadith into a modern Islamic visual card
/// for WhatsApp / Instagram Stories / system sharing.
class ShareCardSheet extends StatefulWidget {
  final String headerLabel;
  final String mainArabicText;
  final String sourceLabel;
  final String? reflectionOrTranslation;

  const ShareCardSheet({
    super.key,
    required this.headerLabel,
    required this.mainArabicText,
    required this.sourceLabel,
    this.reflectionOrTranslation,
  });

  static Future<void> show(
    BuildContext context, {
    required String headerLabel,
    required String mainArabicText,
    required String sourceLabel,
    String? reflectionOrTranslation,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ShareCardSheet(
        headerLabel: headerLabel,
        mainArabicText: mainArabicText,
        sourceLabel: sourceLabel,
        reflectionOrTranslation: reflectionOrTranslation,
      ),
    );
  }

  @override
  State<ShareCardSheet> createState() => _ShareCardSheetState();
}

class _ShareCardSheetState extends State<ShareCardSheet> {
  final GlobalKey _repaintKey = GlobalKey();
  int _selectedStyle = 0;
  bool _isSharing = false;

  static const _styles = [
    (
      name: 'زمردي ليلي',
      bgStart: Color(0xFF14362F),
      bgEnd: Color(0xFF0A1D19),
      text: Color(0xFFF6F0E4),
      sub: Color(0xFFA3BDB4),
      gold: Color(0xFFD8B37B),
    ),
    (
      name: 'كريمي هادئ',
      bgStart: Color(0xFFFBF8F2),
      bgEnd: Color(0xFFEDE5D6),
      text: Color(0xFF132823),
      sub: Color(0xFF566D66),
      gold: Color(0xFFB08248),
    ),
    (
      name: 'ورقي مذهّب',
      bgStart: Color(0xFFF3E7D1),
      bgEnd: Color(0xFFE4D1B1),
      text: Color(0xFF2B1E12),
      sub: Color(0xFF6B5540),
      gold: Color(0xFF8F5E2B),
    ),
  ];

  Future<void> _shareAsImage() async {
    setState(() => _isSharing = true);
    try {
      final boundary = _repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final tempDir = await getTemporaryDirectory();
      final file = File(
        p.join(
          tempDir.path,
          'tarteel_card_${DateTime.now().millisecondsSinceEpoch}.png',
        ),
      );
      await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: '${widget.mainArabicText}\n— ${widget.sourceLabel} | تطبيق ترتيل',
        ),
      );
    } catch (_) {
      await SharePlus.instance.share(
        ShareParams(
          text: '${widget.mainArabicText}\n— ${widget.sourceLabel} | تطبيق ترتيل',
        ),
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = _styles[_selectedStyle];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s24,
          AppSpacing.s8,
          AppSpacing.s24,
          AppSpacing.s24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'بطاقة المشاركة الراقية',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.s16),
            RepaintBoundary(
              key: _repaintKey,
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.s24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [style.bgStart, style.bgEnd],
                  ),
                  border: Border.all(
                    color: style.gold.withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: style.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            widget.headerLabel,
                            style: TextStyle(
                              fontFamily: AppTypography.uiFont,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: style.gold,
                            ),
                          ),
                        ),
                        const TarteelBrandMark(size: 30, withContainer: false),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s24),
                    Text(
                      widget.mainArabicText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTypography.quranFont,
                        fontSize: widget.mainArabicText.length > 220 ? 19 : 23,
                        height: 2.0,
                        color: style.text,
                      ),
                    ),
                    if (widget.reflectionOrTranslation != null &&
                        widget.reflectionOrTranslation!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s16),
                      Text(
                        widget.reflectionOrTranslation!,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.uiFont,
                          fontSize: 13,
                          height: 1.6,
                          color: style.sub,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.s24),
                    Divider(color: style.gold.withValues(alpha: 0.25)),
                    const SizedBox(height: AppSpacing.s12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            widget.sourceLabel,
                            style: TextStyle(
                              fontFamily: AppTypography.uiFont,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: style.gold,
                            ),
                          ),
                        ),
                        Text(
                          'ترتيل • Tarteel',
                          style: TextStyle(
                            fontFamily: AppTypography.uiFont,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: style.sub,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_styles.length, (idx) {
                final selected = idx == _selectedStyle;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: ChoiceChip(
                    label: Text(_styles[idx].name),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedStyle = idx),
                  ),
                );
              }),
            ),
            const SizedBox(height: AppSpacing.s16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(
                          text:
                              '${widget.mainArabicText}\n— ${widget.sourceLabel}',
                        ),
                      );
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم نسخ النص بنجاح')),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('نسخ النص'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _isSharing ? null : _shareAsImage,
                    icon: _isSharing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share_rounded, size: 18),
                    label: const Text('مشاركة كبطاقة مصورة'),
                    style: FilledButton.styleFrom(
                      backgroundColor: c.accent,
                      foregroundColor: c.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
