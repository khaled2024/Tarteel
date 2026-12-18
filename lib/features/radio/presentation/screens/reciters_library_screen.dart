import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/database/models/content_models.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';

class LibraryReciter {
  final String id;
  final String nameAr;
  final String styleAr;
  final String filterCategory; // 'murattal' | 'haramain' | 'mujawwad'
  final String avatarLetter;
  final Color tint;
  final String totalQuranSizeLabel;
  final bool isAppDefaultCapable;

  const LibraryReciter({
    required this.id,
    required this.nameAr,
    required this.styleAr,
    required this.filterCategory,
    required this.avatarLetter,
    required this.tint,
    required this.totalQuranSizeLabel,
    this.isAppDefaultCapable = false,
  });
}

const List<LibraryReciter> kLibraryReciters = [
  LibraryReciter(
    id: 'Alafasy_128kbps',
    nameAr: 'مشاري راشد العفاسي',
    styleAr: 'تلاوة مرتلة هادئة',
    filterCategory: 'murattal',
    avatarLetter: 'م',
    tint: Color(0xFF8C6239),
    totalQuranSizeLabel: '١.٣٥ جيجابايت',
    isAppDefaultCapable: true,
  ),
  LibraryReciter(
    id: 'Minshawy_Murattal_128kbps',
    nameAr: 'محمد صديق المنشاوي',
    styleAr: 'تلاوة خاشعة مرتلة',
    filterCategory: 'murattal',
    avatarLetter: 'م',
    tint: Color(0xFFC28E2B),
    totalQuranSizeLabel: '١.٤٢ جيجابايت',
    isAppDefaultCapable: true,
  ),
  LibraryReciter(
    id: 'Husary_128kbps',
    nameAr: 'محمود خليل الحصري',
    styleAr: 'المصحف المرتل المتقن',
    filterCategory: 'murattal',
    avatarLetter: 'م',
    tint: Color(0xFF1F6F54),
    totalQuranSizeLabel: '١.٤٨ جيجابايت',
    isAppDefaultCapable: true,
  ),
  LibraryReciter(
    id: 'Abdul_Basit_Murattal_192kbps',
    nameAr: 'عبد الباسط عبد الصمد',
    styleAr: 'ترتيل عذب',
    filterCategory: 'mujawwad',
    avatarLetter: 'ع',
    tint: Color(0xFF5A5B9F),
    totalQuranSizeLabel: '١.٦٠ جيجابايت',
    isAppDefaultCapable: true,
  ),
  LibraryReciter(
    id: 'Sudais_128kbps',
    nameAr: 'عبد الرحمن السديس',
    styleAr: 'إمام الحرم المكي',
    filterCategory: 'haramain',
    avatarLetter: 'ع',
    tint: Color(0xFF2B7A9B),
    totalQuranSizeLabel: '١.٢٥ جيجابايت',
  ),
  LibraryReciter(
    id: 'MaherAlMuaiqly128kbps',
    nameAr: 'ماهر المعيقلي',
    styleAr: 'تلاوة الحرم المكي',
    filterCategory: 'haramain',
    avatarLetter: 'م',
    tint: Color(0xFF1F5E4B),
    totalQuranSizeLabel: '١.٢٨ جيجابايت',
    isAppDefaultCapable: true,
  ),
  LibraryReciter(
    id: 'Banna_128kbps',
    nameAr: 'محمود علي البنا',
    styleAr: 'تلاوة مصرية خاشعة',
    filterCategory: 'mujawwad',
    avatarLetter: 'م',
    tint: Color(0xFF6A4C93),
    totalQuranSizeLabel: '١.٤٥ جيجابايت',
  ),
  LibraryReciter(
    id: 'Shuraim_128kbps',
    nameAr: 'سعود الشريم',
    styleAr: 'تلاوة الحرم المكي',
    filterCategory: 'haramain',
    avatarLetter: 'س',
    tint: Color(0xFF2F6D80),
    totalQuranSizeLabel: '١.٢٢ جيجابايت',
  ),
  LibraryReciter(
    id: 'Dosari_128kbps',
    nameAr: 'ياسر الدوسري',
    styleAr: 'إمام الحرم المكي',
    filterCategory: 'haramain',
    avatarLetter: 'ي',
    tint: Color(0xFF9E5A47),
    totalQuranSizeLabel: '١.٣٢ جيجابايت',
  ),
  LibraryReciter(
    id: 'Ajmy_128kbps',
    nameAr: 'أحمد بن علي العجمي',
    styleAr: 'تلاوة مرتلة',
    filterCategory: 'murattal',
    avatarLetter: 'أ',
    tint: Color(0xFF3A7D5C),
    totalQuranSizeLabel: '١.٣٠ جيجابايت',
  ),
  LibraryReciter(
    id: 'Ghamdi_128kbps',
    nameAr: 'سعد الغامدي',
    styleAr: 'تلاوة هادئة مرتلة',
    filterCategory: 'murattal',
    avatarLetter: 'س',
    tint: Color(0xFFB07D32),
    totalQuranSizeLabel: '١.٣٤ جيجابايت',
  ),
  LibraryReciter(
    id: 'Fares_128kbps',
    nameAr: 'فارس عباد',
    styleAr: 'تلاوة خاشعة',
    filterCategory: 'murattal',
    avatarLetter: 'ف',
    tint: Color(0xFF4E6B8A),
    totalQuranSizeLabel: '١.٣٦ جيجابايت',
  ),
  LibraryReciter(
    id: 'KhalidJalil_128kbps',
    nameAr: 'خالد الجليل',
    styleAr: 'تلاوة خاشعة مؤثرة',
    filterCategory: 'murattal',
    avatarLetter: 'خ',
    tint: Color(0xFF285943),
    totalQuranSizeLabel: '١.٣٨ جيجابايت',
  ),
  LibraryReciter(
    id: 'NasserQatami_128kbps',
    nameAr: 'ناصر القطامي',
    styleAr: 'تلاوة ندية مرتلة',
    filterCategory: 'murattal',
    avatarLetter: 'ن',
    tint: Color(0xFF7B5EA7),
    totalQuranSizeLabel: '١.٣٤ جيجابايت',
  ),
  LibraryReciter(
    id: 'WadeeYamani_128kbps',
    nameAr: 'وديع اليمني',
    styleAr: 'تلاوة هادئة عذبة',
    filterCategory: 'murattal',
    avatarLetter: 'و',
    tint: Color(0xFF3B7A8C),
    totalQuranSizeLabel: '١.٣٢ جيجابايت',
  ),
  LibraryReciter(
    id: 'AbuBakrShatri_128kbps',
    nameAr: 'أبو بكر الشاطري',
    styleAr: 'ترتيل خاشع',
    filterCategory: 'murattal',
    avatarLetter: 'أ',
    tint: Color(0xFF96613D),
    totalQuranSizeLabel: '١.٣٥ جيجابايت',
  ),
  LibraryReciter(
    id: 'MuhammadAyyub_128kbps',
    nameAr: 'محمد أيوب',
    styleAr: 'إمام المسجد النبوي',
    filterCategory: 'haramain',
    avatarLetter: 'م',
    tint: Color(0xFF2E6B5E),
    totalQuranSizeLabel: '١.٤٠ جيجابايت',
  ),
  LibraryReciter(
    id: 'MuhammadJibreel_128kbps',
    nameAr: 'محمد جبريل',
    styleAr: 'تلاوة مصرية خاشعة',
    filterCategory: 'mujawwad',
    avatarLetter: 'م',
    tint: Color(0xFF8E4A49),
    totalQuranSizeLabel: '١.٤٤ جيجابايت',
  ),
  LibraryReciter(
    id: 'MustafaIsmail_128kbps',
    nameAr: 'مصطفى إسماعيل',
    styleAr: 'المصحف المجود',
    filterCategory: 'mujawwad',
    avatarLetter: 'م',
    tint: Color(0xFFB2842D),
    totalQuranSizeLabel: '١.٦٥ جيجابايت',
  ),
  LibraryReciter(
    id: 'HaniRifai_128kbps',
    nameAr: 'هاني الرفاعي',
    styleAr: 'تلاوة خاشعة مؤثرة',
    filterCategory: 'murattal',
    avatarLetter: 'هـ',
    tint: Color(0xFF4F5D8C),
    totalQuranSizeLabel: '١.٣١ جيجابايت',
  ),
];

/// Dedicated Reciters Library Screen:
/// - Search & filter 12 reciters by style
/// - Tap any Sheikh to browse all 114 Surahs with individual & total sizes,
///   stream continuous full-Surah audio, or download Surahs / full Quran offline.
class RecitersLibraryScreen extends ConsumerStatefulWidget {
  const RecitersLibraryScreen({super.key});

  @override
  ConsumerState<RecitersLibraryScreen> createState() =>
      _RecitersLibraryScreenState();
}

class _RecitersLibraryScreenState extends ConsumerState<RecitersLibraryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _filter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final filtered = kLibraryReciters.where((r) {
      if (_filter != 'all' && r.filterCategory != _filter) return false;
      if (_query.trim().isNotEmpty &&
          !r.nameAr.contains(_query.trim()) &&
          !r.styleAr.contains(_query.trim())) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('مكتبة القراء والمصحف الصوتي')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s8,
            AppSpacing.s16,
            AppSpacing.s32,
          ),
          children: [
            // ── Hero Banner ──
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [c.accent, c.accent.withValues(alpha: 0.78)],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: c.accent.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Icon(
                      Icons.mic_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'القرآن الكريم كاملاً',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'اختر القارئ للاستماع أو تحميل السور والمصحف كاملاً بأحجام واضحة',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Search Bar ──
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'ابحث عن قارئ...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: c.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: c.borderSubtle),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: c.borderSubtle),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // ── Style Filter Chips ──
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final cat in const [
                    ('all', 'الكل'),
                    ('murattal', 'مرتل'),
                    ('haramain', 'أئمة الحرمين'),
                    ('mujawwad', 'ترتيل وتجويد'),
                  ])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(cat.$2),
                        selected: _filter == cat.$1,
                        selectedColor: c.accentSoft,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _filter = cat.$1);
                        },
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Reciters List ──
            ...filtered.map((reciter) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CalmCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ReciterSurahsScreen(reciter: reciter),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: reciter.tint,
                        child: Text(
                          reciter.avatarLetter,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reciter.nameAr,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: reciter.tint.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    reciter.styleAr,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: reciter.tint,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.goldSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '١١٤ سورة • ~${reciter.totalQuranSizeLabel}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: c.gold,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'تصفح السور والتحميل',
                        style: IconButton.styleFrom(
                          backgroundColor: c.accentSoft,
                          foregroundColor: c.accent,
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ReciterSurahsScreen(reciter: reciter),
                            ),
                          );
                        },
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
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

/// Complete 114-Surah view for a specific Reciter with individual Surah sizes,
/// total Quran size, full-Surah streaming, single-Surah download, and full-Quran download.
class ReciterSurahsScreen extends ConsumerStatefulWidget {
  final LibraryReciter reciter;

  const ReciterSurahsScreen({super.key, required this.reciter});

  @override
  ConsumerState<ReciterSurahsScreen> createState() =>
      _ReciterSurahsScreenState();
}

class _ReciterSurahsScreenState extends ConsumerState<ReciterSurahsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final Dio _dio = Dio();
  String _query = '';

  final Map<int, int> _downloadedBytes = {};
  final Map<int, double> _activeDownloads = {};
  bool _isDownloadingAll = false;
  bool _cancelBatch = false;

  @override
  void initState() {
    super.initState();
    _scanDownloadedSurahs();
  }

  @override
  void dispose() {
    _cancelBatch = true;
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Realistic MB estimate per Surah based on Mushaf page/ayah length (~128kbps MP3)
  static double estimateSurahMb(SurahEntity s) {
    // Al-Fatihah (7 short ayahs) ~ 0.8 MB, Al-Baqarah (286 long ayahs) ~ 118 MB
    final est = (s.ayahCount * 0.42).clamp(0.4, 120.0);
    // Fine-tune very short surahs
    if (s.ayahCount <= 5) return 0.4;
    if (s.ayahCount <= 11) return (s.ayahCount * 0.11).clamp(0.5, 2.2);
    return est;
  }

  String _formatMb(double mb) {
    if (mb >= 1024) {
      final gb = (mb / 1024).toStringAsFixed(2);
      return '${ArabicNormalizer.toArabicDigits(gb)} ج.ب';
    }
    final formatted = mb >= 10 ? mb.round().toString() : mb.toStringAsFixed(1);
    return '${ArabicNormalizer.toArabicDigits(formatted)} م.ب';
  }

  Future<void> _scanDownloadedSurahs() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final reciterDir =
          Directory(p.join(dir.path, 'full_surahs', widget.reciter.id));
      if (!await reciterDir.exists()) return;
      final found = <int, int>{};
      await for (final entity in reciterDir.list()) {
        if (entity is File && entity.path.endsWith('.mp3')) {
          final name = p.basenameWithoutExtension(entity.path);
          final id = int.tryParse(name);
          if (id != null) {
            final len = await entity.length();
            if (len > 10000) found[id] = len;
          }
        }
      }
      if (mounted) {
        setState(() {
          _downloadedBytes
            ..clear()
            ..addAll(found);
        });
      }
    } catch (_) {}
  }

  Future<void> _downloadSurah(SurahEntity surah) async {
    if (_activeDownloads.containsKey(surah.id)) return;
    final url =
        TarteelAudioController.buildFullSurahUrl(widget.reciter.id, surah.id);
    if (url == null) return;

    setState(() => _activeDownloads[surah.id] = 0.01);
    try {
      final path = await TarteelAudioController.fullSurahLocalPath(
        widget.reciter.id,
        surah.id,
      );
      await File(path).parent.create(recursive: true);
      await _dio.download(
        url,
        path,
        onReceiveProgress: (rec, total) {
          if (mounted && total > 0) {
            setState(() => _activeDownloads[surah.id] = rec / total);
          }
        },
      );
      final len = await File(path).length();
      if (mounted) {
        setState(() {
          _activeDownloads.remove(surah.id);
          _downloadedBytes[surah.id] = len;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _activeDownloads.remove(surah.id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تحميل سورة ${surah.nameAr}')),
        );
      }
    }
  }

  Future<void> _deleteSurah(SurahEntity surah) async {
    try {
      final path = await TarteelAudioController.fullSurahLocalPath(
        widget.reciter.id,
        surah.id,
      );
      final f = File(path);
      if (await f.exists()) await f.delete();
      if (mounted) {
        setState(() => _downloadedBytes.remove(surah.id));
      }
    } catch (_) {}
  }

  Future<void> _toggleDownloadAll(List<SurahEntity> surahs) async {
    if (_isDownloadingAll) {
      setState(() => _cancelBatch = true);
      return;
    }
    setState(() {
      _isDownloadingAll = true;
      _cancelBatch = false;
    });
    for (final s in surahs) {
      if (_cancelBatch || !mounted) break;
      if (_downloadedBytes.containsKey(s.id)) continue;
      await _downloadSurah(s);
    }
    if (mounted) {
      setState(() {
        _isDownloadingAll = false;
        _cancelBatch = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final contentDb = ref.read(contentDatabaseProvider);
    final allSurahs = contentDb.getAllSurahs();
    final audioState = ref.watch(audioControllerProvider);
    final settings = ref.watch(appSettingsProvider);
    final isDefault = settings.selectedReciterId == widget.reciter.id;

    final filtered = allSurahs.where((s) {
      if (_query.trim().isEmpty) return true;
      return ArabicNormalizer.normalize(s.nameAr)
              .contains(ArabicNormalizer.normalize(_query)) ||
          s.id.toString() == _query.trim();
    }).toList();

    final downloadedMb = _downloadedBytes.values.fold<int>(0, (a, b) => a + b) /
        (1024 * 1024);

    return Scaffold(
      appBar: AppBar(title: Text(widget.reciter.nameAr)),
      body: SafeArea(
        child: Column(
          children: [
            // ── Reciter Summary & Full-Quran Download Card ──
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s8,
                AppSpacing.s16,
                AppSpacing.s8,
              ),
              child: CalmCard(
                padding: const EdgeInsets.all(14),
                borderColor: widget.reciter.tint.withValues(alpha: 0.4),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: widget.reciter.tint,
                          child: Text(
                            widget.reciter.avatarLetter,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.reciter.styleAr} • ١١٤ سورة',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'حجم المصحف كاملاً: ~${widget.reciter.totalQuranSizeLabel} • محمّل: ${ArabicNormalizer.toArabicDigits(_downloadedBytes.length)} (${_formatMb(downloadedMb)})',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  _isDownloadingAll ? c.gold : c.accent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => _toggleDownloadAll(allSurahs),
                            icon: Icon(
                              _isDownloadingAll
                                  ? Icons.stop_rounded
                                  : Icons.cloud_download_outlined,
                              size: 18,
                            ),
                            label: Text(
                              _isDownloadingAll
                                  ? 'إيقاف التحميل'
                                  : 'تحميل المصحف كاملاً',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        if (widget.reciter.isAppDefaultCapable) ...[
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: isDefault ? c.goldSoft : null,
                              side: BorderSide(
                                color: isDefault ? c.gold : c.borderSubtle,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: isDefault
                                ? null
                                : () {
                                    HapticFeedback.selectionClick();
                                    ref
                                        .read(appSettingsProvider.notifier)
                                        .setSelectedReciter(widget.reciter.id);
                                  },
                            icon: Icon(
                              isDefault
                                  ? Icons.check_circle_rounded
                                  : Icons.star_outline_rounded,
                              size: 18,
                              color: c.gold,
                            ),
                            label: Text(
                              isDefault ? 'القارئ الحالي' : 'تعيين كافتراضي',
                              style: TextStyle(fontSize: 12, color: c.gold),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Search Surah ──
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: 4,
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'ابحث عن سورة...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  filled: true,
                  fillColor: c.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.borderSubtle),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.borderSubtle),
                  ),
                ),
              ),
            ),

            // ── 114 Surahs List ──
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: AppSpacing.s32),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  thickness: 1,
                  indent: 64,
                  endIndent: AppSpacing.s16,
                  color: c.borderSubtle,
                ),
                itemBuilder: (_, idx) {
                  final s = filtered[idx];
                  final downloadedBytes = _downloadedBytes[s.id];
                  final isDownloaded = downloadedBytes != null;
                  final progress = _activeDownloads[s.id];
                  final sizeLabel = isDownloaded
                      ? _formatMb(downloadedBytes / (1024 * 1024))
                      : '~${_formatMb(estimateSurahMb(s))}';

                  final isPlayingThis = audioState.hasActiveSession &&
                      audioState.currentSurahId == s.id &&
                      audioState.subtitleAr == widget.reciter.nameAr &&
                      audioState.isPlaying;

                  return Material(
                    color: isPlayingThis
                        ? c.accentSoft.withValues(alpha: 0.45)
                        : Colors.transparent,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16,
                        vertical: 10,
                      ),
                      child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: isDownloaded
                              ? c.accentSoft
                              : widget.reciter.tint.withValues(alpha: 0.14),
                          child: Text(
                            ArabicNormalizer.toArabicDigits(s.id),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color:
                                  isDownloaded ? c.accent : widget.reciter.tint,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'سورة ${s.nameAr}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${s.revelationType} • ${ArabicNormalizer.toArabicDigits(s.ayahCount)} آية • $sizeLabel',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        // Download / Progress / Delete button
                        if (progress != null)
                          SizedBox(
                            width: 36,
                            height: 36,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 2.5,
                                color: c.accent,
                              ),
                            ),
                          )
                        else if (isDownloaded)
                          IconButton(
                            tooltip: 'حذف السورة المحملة',
                            onPressed: () => _deleteSurah(s),
                            icon: Icon(
                              Icons.check_circle_rounded,
                              color: c.accent,
                            ),
                          )
                        else
                          IconButton(
                            tooltip: 'تحميل السورة ($sizeLabel)',
                            onPressed: () => _downloadSurah(s),
                            icon: Icon(
                              Icons.cloud_download_outlined,
                              color: c.gold,
                            ),
                          ),
                        const SizedBox(width: 4),
                        // Play / Pause full Surah
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor:
                                isPlayingThis ? c.accent : c.accentSoft,
                            foregroundColor:
                                isPlayingThis ? Colors.white : c.accent,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            if (isPlayingThis) {
                              ref
                                  .read(audioControllerProvider.notifier)
                                  .togglePlayPause();
                            } else {
                              ref
                                  .read(audioControllerProvider.notifier)
                                  .playFullSurah(
                                    surahId: s.id,
                                    surahName: s.nameAr,
                                    overrideReciterId: widget.reciter.id,
                                    overrideReciterName: widget.reciter.nameAr,
                                  );
                            }
                          },
                          icon: Icon(
                            isPlayingThis
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                        ),
                      ],
                    ),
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
