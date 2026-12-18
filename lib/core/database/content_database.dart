import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../utils/arabic_normalizer.dart';
import 'models/content_models.dart';

/// Read-only offline database housing the complete Quran (114 Surahs, 6,236 Ayahs),
/// FTS5 search index, Tafsir Al-Muyassar, Tap-a-Word meanings, Thematic Quran,
/// Verified Adhkar, 99 Names of Allah, and Nawawi/Daily Hadiths.
class ContentDatabase {
  static const String _assetPath = 'assets/db/content.db';
  static const String _targetFileName = 'tarteel_content_2026_2_0.db';

  final Database _db;
  List<SurahEntity>? _cachedSurahs;

  ContentDatabase._(this._db);

  /// Copies pre-populated `assets/db/content.db` on first run and opens it read-only.
  static Future<ContentDatabase> initialize() async {
    final dir = await getApplicationSupportDirectory();
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    final targetFile = File(p.join(dir.path, _targetFileName));

    if (!targetFile.existsSync() || targetFile.lengthSync() < 1000000) {
      final byteData = await rootBundle.load(_assetPath);
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      await targetFile.writeAsBytes(bytes, flush: true);
    }

    final db = sqlite3.open(targetFile.path, mode: OpenMode.readOnly);
    return ContentDatabase._(db);
  }

  /// Direct file opener for fast unit and widget tests without platform channels.
  factory ContentDatabase.openFile(String path) {
    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    return ContentDatabase._(db);
  }

  void dispose() {
    _db.close();
  }

  // ==================== SURAHS & AYAHS ====================

  List<SurahEntity> getAllSurahs() {
    if (_cachedSurahs != null) return _cachedSurahs!;
    final rows = _db.select('SELECT * FROM surahs ORDER BY id ASC;');
    _cachedSurahs = rows.map(SurahEntity.fromRow).toList(growable: false);
    return _cachedSurahs!;
  }

  SurahEntity getSurahById(int surahId) {
    final all = getAllSurahs();
    return all.firstWhere(
      (s) => s.id == surahId,
      orElse: () => all.first,
    );
  }

  List<AyahEntity> getAyahsBySurah(int surahId) {
    final rows = _db.select(
      '''
      SELECT a.*, s.name_ar AS surah_name_ar
      FROM ayahs a
      JOIN surahs s ON s.id = a.surah_id
      WHERE a.surah_id = ?
      ORDER BY a.ayah_number ASC;
      ''',
      [surahId],
    );
    return rows.map(AyahEntity.fromRow).toList(growable: false);
  }

  List<AyahEntity> getAyahsByPage(int pageNumber) {
    final safePage = pageNumber.clamp(1, 604);
    final rows = _db.select(
      '''
      SELECT a.*, s.name_ar AS surah_name_ar
      FROM ayahs a
      JOIN surahs s ON s.id = a.surah_id
      WHERE a.page_number = ?
      ORDER BY a.id ASC;
      ''',
      [safePage],
    );
    return rows.map(AyahEntity.fromRow).toList(growable: false);
  }

  AyahEntity? getAyahBySurahAndNumber(int surahId, int ayahNumber) {
    final rows = _db.select(
      '''
      SELECT a.*, s.name_ar AS surah_name_ar
      FROM ayahs a
      JOIN surahs s ON s.id = a.surah_id
      WHERE a.surah_id = ? AND a.ayah_number = ?
      LIMIT 1;
      ''',
      [surahId, ayahNumber],
    );
    if (rows.isEmpty) return null;
    return AyahEntity.fromRow(rows.first);
  }

  AyahEntity getAyahOfTheDay(DateTime date) {
    // Curated comforting ayahs rotated gently by day of year.
    const comfortingRefs = <(int, int)>[
      (13, 28),
      (94, 5),
      (2, 186),
      (93, 5),
      (65, 3),
      (39, 53),
      (2, 286),
      (3, 173),
      (48, 4),
      (20, 46),
      (21, 87),
      (40, 60),
    ];
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays;
    final pick = comfortingRefs[dayOfYear.abs() % comfortingRefs.length];
    return getAyahBySurahAndNumber(pick.$1, pick.$2) ??
        getAyahsBySurah(1).first;
  }

  /// Returns starting info for all 30 Juz: (juzNumber, startPage, surahId, surahName, ayahNumber).
  List<({int juz, int page, int surahId, String surahName, int ayahNumber})>
      getJuzIndex() {
    final rows = _db.select('''
      SELECT a.juz_number, a.page_number, a.surah_id, s.name_ar, a.ayah_number
      FROM ayahs a
      JOIN surahs s ON s.id = a.surah_id
      WHERE a.id IN (
        SELECT MIN(id) FROM ayahs GROUP BY juz_number
      )
      ORDER BY a.juz_number ASC;
    ''');
    return rows
        .map(
          (r) => (
            juz: r['juz_number'] as int,
            page: r['page_number'] as int,
            surahId: r['surah_id'] as int,
            surahName: r['name_ar'] as String,
            ayahNumber: r['ayah_number'] as int,
          ),
        )
        .toList(growable: false);
  }

  // ==================== INSTANT FTS5 SEARCH & QUICK JUMP ====================

  /// Instant diacritic-insensitive search across all 6,236 Ayahs via FTS5 (<15ms).
  /// Also supports `surah:ayah` (e.g. `2:255`) or page number (`1..604`).
  List<AyahEntity> searchQuran(String rawQuery, {int limit = 40}) {
    final trimmed = ArabicNormalizer.normalizeDigits(rawQuery).trim();
    if (trimmed.isEmpty) return const [];

    // 1. Direct Surah:Ayah jump (e.g. "2:255" or "18:10")
    final refMatch = RegExp(r'^(\d{1,3})\s*[:/،-]\s*(\d{1,3})$').firstMatch(trimmed);
    if (refMatch != null) {
      final sId = int.tryParse(refMatch.group(1)!);
      final aNum = int.tryParse(refMatch.group(2)!);
      if (sId != null && aNum != null) {
        final exact = getAyahBySurahAndNumber(sId, aNum);
        if (exact != null) return [exact];
      }
    }

    // 2. Direct page number jump (1..604)
    final pageNum = int.tryParse(trimmed);
    if (pageNum != null && pageNum >= 1 && pageNum <= 604) {
      return getAyahsByPage(pageNum);
    }

    // 3. FTS5 full-text search
    final ftsQuery = ArabicNormalizer.toFts5Query(trimmed);
    if (ftsQuery.isEmpty) return const [];

    final rows = _db.select(
      '''
      SELECT a.*, s.name_ar AS surah_name_ar
      FROM ayahs_fts f
      JOIN ayahs a ON a.id = f.rowid
      JOIN surahs s ON s.id = a.surah_id
      WHERE ayahs_fts MATCH ?
      ORDER BY bm25(ayahs_fts) ASC, a.id ASC
      LIMIT ?;
      ''',
      [ftsQuery, limit],
    );
    return rows.map(AyahEntity.fromRow).toList(growable: false);
  }

  /// Matching Surahs by Arabic or English name.
  List<SurahEntity> searchSurahs(String rawQuery) {
    final clean = ArabicNormalizer.normalize(rawQuery).toLowerCase();
    if (clean.isEmpty) return getAllSurahs();
    return getAllSurahs().where((s) {
      return s.nameClean.contains(clean) ||
          s.nameEn.toLowerCase().contains(clean) ||
          s.id.toString() == clean;
    }).toList(growable: false);
  }

  // ==================== WORD MEANINGS & THEMATIC QURAN ====================

  Map<int, List<WordMeaningEntity>> getWordMeaningsForSurah(int surahId) {
    final rows = _db.select(
      'SELECT * FROM word_meanings WHERE surah_id = ? ORDER BY ayah_number ASC;',
      [surahId],
    );
    final grouped = <int, List<WordMeaningEntity>>{};
    for (final r in rows) {
      final entity = WordMeaningEntity.fromRow(r);
      grouped.putIfAbsent(entity.ayahId, () => []).add(entity);
    }
    return grouped;
  }

  Map<int, List<WordMeaningEntity>> getWordMeaningsForPage(int pageNumber) {
    final rows = _db.select(
      '''
      SELECT wm.*
      FROM word_meanings wm
      JOIN ayahs a ON a.id = wm.ayah_id
      WHERE a.page_number = ?;
      ''',
      [pageNumber],
    );
    final grouped = <int, List<WordMeaningEntity>>{};
    for (final r in rows) {
      final entity = WordMeaningEntity.fromRow(r);
      grouped.putIfAbsent(entity.ayahId, () => []).add(entity);
    }
    return grouped;
  }

  List<QuranTopicEntity> getQuranTopics() {
    final rows = _db.select('''
      SELECT t.*, COUNT(ta.ayah_id) AS ayah_count
      FROM quran_topics t
      LEFT JOIN topic_ayahs ta ON ta.topic_id = t.id
      GROUP BY t.id
      ORDER BY t.id ASC;
    ''');
    return rows
        .map(
          (r) => QuranTopicEntity(
            id: r['id'] as int,
            title: r['title'] as String,
            subtitle: r['subtitle'] as String,
            iconName: r['icon_name'] as String,
            ayahCount: r['ayah_count'] as int? ?? 0,
          ),
        )
        .toList(growable: false);
  }

  List<AyahEntity> getAyahsForTopic(int topicId) {
    final rows = _db.select(
      '''
      SELECT a.*, s.name_ar AS surah_name_ar
      FROM topic_ayahs ta
      JOIN ayahs a ON a.id = ta.ayah_id
      JOIN surahs s ON s.id = a.surah_id
      WHERE ta.topic_id = ?
      ORDER BY ta.sort_order ASC;
      ''',
      [topicId],
    );
    return rows.map(AyahEntity.fromRow).toList(growable: false);
  }

  // ==================== ADHKAR, MOODS & RUQYAH ====================

  List<AdhkarCategoryEntity> getAdhkarCategories() {
    final rows = _db.select('''
      SELECT c.*, COUNT(i.id) AS item_count
      FROM adhkar_categories c
      LEFT JOIN adhkar_items i ON i.category_id = c.id
      GROUP BY c.id
      ORDER BY c.sort_order ASC;
    ''');
    return rows
        .map(
          (r) => AdhkarCategoryEntity(
            id: r['id'] as int,
            slug: r['slug'] as String,
            title: r['title'] as String,
            subtitle: r['subtitle'] as String,
            timeContext: r['time_context'] as String,
            seasonTag: r['season_tag'] as String,
            iconName: r['icon_name'] as String,
            sortOrder: r['sort_order'] as int,
            itemCount: r['item_count'] as int? ?? 0,
          ),
        )
        .toList(growable: false);
  }

  AdhkarCategoryEntity? getAdhkarCategoryBySlug(String slug) {
    final categories = getAdhkarCategories();
    for (final c in categories) {
      if (c.slug == slug) return c;
    }
    return null;
  }

  List<AdhkarItemEntity> getAdhkarItemsByCategory(int categoryId) {
    final rows = _db.select(
      'SELECT * FROM adhkar_items WHERE category_id = ? ORDER BY sort_order ASC;',
      [categoryId],
    );
    return rows.map(AdhkarItemEntity.fromRow).toList(growable: false);
  }

  List<AdhkarItemEntity> getAdhkarItemsBySlug(String slug) {
    final rows = _db.select(
      '''
      SELECT i.*
      FROM adhkar_items i
      JOIN adhkar_categories c ON c.id = i.category_id
      WHERE c.slug = ?
      ORDER BY i.sort_order ASC;
      ''',
      [slug],
    );
    return rows.map(AdhkarItemEntity.fromRow).toList(growable: false);
  }

  List<AdhkarItemEntity> getAdhkarByMood(String moodKey) {
    final rows = _db.select(
      "SELECT * FROM adhkar_items WHERE ',' || mood_tags || ',' LIKE ? ORDER BY category_id DESC, sort_order ASC;",
      ['%,$moodKey,%'],
    );
    return rows.map(AdhkarItemEntity.fromRow).toList(growable: false);
  }

  // ==================== 99 NAMES & HADITHS ====================

  List<NameOfAllahEntity> getNamesOfAllah() {
    final rows = _db.select('SELECT * FROM names_of_allah ORDER BY id ASC;');
    return rows.map(NameOfAllahEntity.fromRow).toList(growable: false);
  }

  List<HadithEntity> getHadiths({String? collection}) {
    if (collection == null) {
      final rows = _db.select('SELECT * FROM hadiths ORDER BY id ASC;');
      return rows.map(HadithEntity.fromRow).toList(growable: false);
    }
    final rows = _db.select(
      'SELECT * FROM hadiths WHERE collection = ? ORDER BY id ASC;',
      [collection],
    );
    return rows.map(HadithEntity.fromRow).toList(growable: false);
  }

  HadithEntity getDailyHadith(DateTime date) {
    final all = getHadiths();
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays;
    return all[dayOfYear.abs() % all.length];
  }
}
