import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'models/user_models.dart';

/// Separate Read/Write SQLite database (`user_data.db`) so content updates
/// never touch or erase the user's bookmarks, reflections, khatmah, or personal duas.
class UserDatabase {
  static const String _fileName = 'tarteel_user_data.db';

  final Database _db;

  UserDatabase._(this._db) {
    _migrate();
  }

  static Future<UserDatabase> initialize() async {
    final dir = await getApplicationSupportDirectory();
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    final file = File(p.join(dir.path, _fileName));
    final db = sqlite3.open(file.path);
    return UserDatabase._(db);
  }

  /// Fast in-memory database for unit & widget testing.
  factory UserDatabase.inMemory() {
    return UserDatabase._(sqlite3.openInMemory());
  }

  void dispose() {
    _db.close();
  }

  void _migrate() {
    _db.execute('''
      CREATE TABLE IF NOT EXISTS bookmarks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        ref_id INTEGER NOT NULL,
        surah_id INTEGER NOT NULL DEFAULT 1,
        ayah_number INTEGER NOT NULL DEFAULT 1,
        page_number INTEGER NOT NULL DEFAULT 1,
        label TEXT NOT NULL DEFAULT '',
        is_ribbon INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      );

      CREATE TABLE IF NOT EXISTS ayah_reflections (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ayah_id INTEGER NOT NULL UNIQUE,
        surah_id INTEGER NOT NULL,
        ayah_number INTEGER NOT NULL,
        surah_name_ar TEXT NOT NULL,
        ayah_snippet TEXT NOT NULL,
        note_text TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );

      CREATE TABLE IF NOT EXISTS personal_duas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'عام',
        is_pinned INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      );

      CREATE TABLE IF NOT EXISTS praying_for_people (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        person_name TEXT NOT NULL,
        dua_note TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'living',
        remind_in_best_times INTEGER NOT NULL DEFAULT 1
      );

      CREATE TABLE IF NOT EXISTS khatmah_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        target_days INTEGER NOT NULL,
        start_date TEXT NOT NULL,
        current_page INTEGER NOT NULL DEFAULT 1,
        is_active INTEGER NOT NULL DEFAULT 1
      );

      CREATE TABLE IF NOT EXISTS fasting_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date_key TEXT NOT NULL UNIQUE,
        type TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT ''
      );

      CREATE TABLE IF NOT EXISTS daily_spiritual_logs (
        date_key TEXT PRIMARY KEY,
        pages_read INTEGER NOT NULL DEFAULT 0,
        adhkar_completed_count INTEGER NOT NULL DEFAULT 0,
        micro_sessions_count INTEGER NOT NULL DEFAULT 0
      );

      CREATE TABLE IF NOT EXISTS downloaded_assets (
        asset_key TEXT PRIMARY KEY,
        asset_type TEXT NOT NULL,
        local_path TEXT NOT NULL,
        size_bytes INTEGER NOT NULL DEFAULT 0
      );
    ''');

    // Seed gentle starter sanctuary entries only once if empty.
    final peopleCount =
        _db.select('SELECT COUNT(*) AS c FROM praying_for_people;').first['c']
            as int;
    if (peopleCount == 0) {
      _db.execute(
        '''
        INSERT INTO praying_for_people (person_name, dua_note, status, remind_in_best_times)
        VALUES
          ('الوالدين الكريمين', 'ربِّ ارحمهما كما ربياني صغيراً، وألبسهما لباس العافية والرضا.', 'living', 1),
          ('أهل بيتي وأحبابي', 'ربنا هب لنا من أزواجنا وذرياتنا قرة أعين واجعلنا للمتقين إماماً.', 'living', 1),
          ('موتانا وموتى المسلمين', 'اللهم اغفر لهم وارحمهم واجعل قبورهم روضة من رياض الجنة.', 'deceased', 1);
        ''',
      );
    }

    final duaCount =
        _db.select('SELECT COUNT(*) AS c FROM personal_duas;').first['c'] as int;
    if (duaCount == 0) {
      _db.execute(
        '''
        INSERT INTO personal_duas (title, body, category, is_pinned, created_at)
        VALUES (
          'دعاء السكينة والتوفيق',
          'اللهم اشرح صدري بالقرآن، وبارك لي في وقتي ورزقي، واختر لي الخير حيث كان ثم أرضني به.',
          'أدعيتي اليومية',
          1,
          ?
        );
        ''',
        [DateTime.now().toIso8601String()],
      );
    }
  }

  static String formatDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // ==================== RIBBON & BOOKMARKS ====================

  BookmarkEntity? getRibbonBookmark() {
    final rows = _db.select(
      'SELECT * FROM bookmarks WHERE is_ribbon = 1 ORDER BY id DESC LIMIT 1;',
    );
    if (rows.isEmpty) return null;
    return BookmarkEntity.fromRow(rows.first);
  }

  void saveRibbonBookmark({
    required int ayahId,
    required int surahId,
    required int ayahNumber,
    required int pageNumber,
    required String label,
  }) {
    _db.execute('DELETE FROM bookmarks WHERE is_ribbon = 1;');
    _db.execute(
      '''
      INSERT INTO bookmarks (type, ref_id, surah_id, ayah_number, page_number, label, is_ribbon, created_at)
      VALUES ('ayah', ?, ?, ?, ?, ?, 1, ?);
      ''',
      [
        ayahId,
        surahId,
        ayahNumber,
        pageNumber,
        label,
        DateTime.now().toIso8601String(),
      ],
    );
  }

  List<BookmarkEntity> getSavedBookmarks() {
    final rows = _db.select(
      'SELECT * FROM bookmarks WHERE is_ribbon = 0 ORDER BY id DESC;',
    );
    return rows.map(BookmarkEntity.fromRow).toList(growable: false);
  }

  bool isAyahBookmarked(int ayahId) {
    final rows = _db.select(
      "SELECT id FROM bookmarks WHERE type = 'ayah' AND ref_id = ? AND is_ribbon = 0 LIMIT 1;",
      [ayahId],
    );
    return rows.isNotEmpty;
  }

  bool toggleAyahBookmark({
    required int ayahId,
    required int surahId,
    required int ayahNumber,
    required int pageNumber,
    required String label,
  }) {
    if (isAyahBookmarked(ayahId)) {
      _db.execute(
        "DELETE FROM bookmarks WHERE type = 'ayah' AND ref_id = ? AND is_ribbon = 0;",
        [ayahId],
      );
      return false;
    }
    _db.execute(
      '''
      INSERT INTO bookmarks (type, ref_id, surah_id, ayah_number, page_number, label, is_ribbon, created_at)
      VALUES ('ayah', ?, ?, ?, ?, ?, 0, ?);
      ''',
      [
        ayahId,
        surahId,
        ayahNumber,
        pageNumber,
        label,
        DateTime.now().toIso8601String(),
      ],
    );
    return true;
  }

  void deleteBookmark(int id) {
    _db.execute('DELETE FROM bookmarks WHERE id = ?;', [id]);
  }

  // ==================== PRIVATE AYAH JOURNAL (دفتر التدبر) ====================

  List<AyahReflectionEntity> getReflections() {
    final rows = _db.select(
      'SELECT * FROM ayah_reflections ORDER BY updated_at DESC;',
    );
    return rows.map(AyahReflectionEntity.fromRow).toList(growable: false);
  }

  AyahReflectionEntity? getReflectionForAyah(int ayahId) {
    final rows = _db.select(
      'SELECT * FROM ayah_reflections WHERE ayah_id = ? LIMIT 1;',
      [ayahId],
    );
    if (rows.isEmpty) return null;
    return AyahReflectionEntity.fromRow(rows.first);
  }

  void upsertReflection({
    required int ayahId,
    required int surahId,
    required int ayahNumber,
    required String surahNameAr,
    required String ayahSnippet,
    required String noteText,
  }) {
    final trimmed = noteText.trim();
    if (trimmed.isEmpty) {
      _db.execute('DELETE FROM ayah_reflections WHERE ayah_id = ?;', [ayahId]);
      return;
    }
    _db.execute(
      '''
      INSERT INTO ayah_reflections (
        ayah_id, surah_id, ayah_number, surah_name_ar, ayah_snippet, note_text, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(ayah_id) DO UPDATE SET
        note_text = excluded.note_text,
        updated_at = excluded.updated_at;
      ''',
      [
        ayahId,
        surahId,
        ayahNumber,
        surahNameAr,
        ayahSnippet,
        trimmed,
        DateTime.now().toIso8601String(),
      ],
    );
  }

  void deleteReflection(int id) {
    _db.execute('DELETE FROM ayah_reflections WHERE id = ?;', [id]);
  }

  // ==================== PERSONAL DUA SANCTUARY ====================

  List<PersonalDuaEntity> getPersonalDuas() {
    final rows = _db.select(
      'SELECT * FROM personal_duas ORDER BY is_pinned DESC, id DESC;',
    );
    return rows.map(PersonalDuaEntity.fromRow).toList(growable: false);
  }

  void addPersonalDua({
    required String title,
    required String body,
    String category = 'عام',
    bool isPinned = false,
  }) {
    _db.execute(
      '''
      INSERT INTO personal_duas (title, body, category, is_pinned, created_at)
      VALUES (?, ?, ?, ?, ?);
      ''',
      [
        title.trim(),
        body.trim(),
        category.trim(),
        isPinned ? 1 : 0,
        DateTime.now().toIso8601String(),
      ],
    );
  }

  void togglePinPersonalDua(int id, bool pinned) {
    _db.execute(
      'UPDATE personal_duas SET is_pinned = ? WHERE id = ?;',
      [pinned ? 1 : 0, id],
    );
  }

  void deletePersonalDua(int id) {
    _db.execute('DELETE FROM personal_duas WHERE id = ?;', [id]);
  }

  List<PrayingForPersonEntity> getPrayingForPeople() {
    final rows = _db.select(
      'SELECT * FROM praying_for_people ORDER BY id DESC;',
    );
    return rows.map(PrayingForPersonEntity.fromRow).toList(growable: false);
  }

  void addPrayingForPerson({
    required String personName,
    required String duaNote,
    String status = 'living',
    bool remindInBestTimes = true,
  }) {
    _db.execute(
      '''
      INSERT INTO praying_for_people (person_name, dua_note, status, remind_in_best_times)
      VALUES (?, ?, ?, ?);
      ''',
      [
        personName.trim(),
        duaNote.trim(),
        status,
        remindInBestTimes ? 1 : 0,
      ],
    );
  }

  void deletePrayingForPerson(int id) {
    _db.execute('DELETE FROM praying_for_people WHERE id = ?;', [id]);
  }

  // ==================== ANTI-GUILT ADAPTIVE KHATMAH ====================

  KhatmahPlanEntity? getActiveKhatmah() {
    final rows = _db.select(
      'SELECT * FROM khatmah_plans WHERE is_active = 1 ORDER BY id DESC LIMIT 1;',
    );
    if (rows.isEmpty) return null;
    return KhatmahPlanEntity.fromRow(rows.first);
  }

  KhatmahPlanEntity startOrResetKhatmah({
    String title = 'ختمتي الهادئة',
    required int targetDays,
    int startPage = 1,
    DateTime? startDate,
  }) {
    _db.execute('UPDATE khatmah_plans SET is_active = 0;');
    final now = startDate ?? DateTime.now();
    _db.execute(
      '''
      INSERT INTO khatmah_plans (title, target_days, start_date, current_page, is_active)
      VALUES (?, ?, ?, ?, 1);
      ''',
      [title, targetDays, now.toIso8601String(), startPage.clamp(1, 604)],
    );
    return getActiveKhatmah()!;
  }

  void updateKhatmahPage(int planId, int newPage, {DateTime? now}) {
    final current = getActiveKhatmah();
    final clamped = newPage.clamp(1, 605);
    _db.execute(
      'UPDATE khatmah_plans SET current_page = ? WHERE id = ?;',
      [clamped, planId],
    );
    if (current != null && clamped > current.currentPage) {
      recordSpiritualActivity(
        pagesDelta: clamped - current.currentPage,
        date: now,
      );
    }
  }

  void extendKhatmahDays(int planId, int extraDays) {
    _db.execute(
      'UPDATE khatmah_plans SET target_days = target_days + ? WHERE id = ?;',
      [extraDays, planId],
    );
  }

  // ==================== CALM SPIRITUAL HEATMAP & FASTING ====================

  void recordSpiritualActivity({
    int pagesDelta = 0,
    int adhkarDelta = 0,
    int microSessionDelta = 0,
    DateTime? date,
  }) {
    final key = formatDateKey(date ?? DateTime.now());
    _db.execute(
      '''
      INSERT INTO daily_spiritual_logs (
        date_key, pages_read, adhkar_completed_count, micro_sessions_count
      ) VALUES (?, ?, ?, ?)
      ON CONFLICT(date_key) DO UPDATE SET
        pages_read = pages_read + excluded.pages_read,
        adhkar_completed_count = adhkar_completed_count + excluded.adhkar_completed_count,
        micro_sessions_count = micro_sessions_count + excluded.micro_sessions_count;
      ''',
      [key, pagesDelta, adhkarDelta, microSessionDelta],
    );
  }

  Map<String, DailySpiritualLogEntity> getSpiritualHeatmap({int days = 35}) {
    final rows = _db.select(
      'SELECT * FROM daily_spiritual_logs ORDER BY date_key DESC LIMIT ?;',
      [days],
    );
    return {
      for (final r in rows)
        (r['date_key'] as String): DailySpiritualLogEntity.fromRow(r),
    };
  }

  List<FastingLogEntity> getFastingLogs() {
    final rows = _db.select(
      'SELECT * FROM fasting_logs ORDER BY date_key DESC LIMIT 90;',
    );
    return rows.map(FastingLogEntity.fromRow).toList(growable: false);
  }

  bool isDateFasted(String dateKey) {
    final rows = _db.select(
      'SELECT id FROM fasting_logs WHERE date_key = ? LIMIT 1;',
      [dateKey],
    );
    return rows.isNotEmpty;
  }

  bool toggleFastingDay({
    required String dateKey,
    String type = 'sunnah',
    String note = '',
  }) {
    if (isDateFasted(dateKey)) {
      _db.execute('DELETE FROM fasting_logs WHERE date_key = ?;', [dateKey]);
      return false;
    }
    _db.execute(
      'INSERT INTO fasting_logs (date_key, type, note) VALUES (?, ?, ?);',
      [dateKey, type, note],
    );
    return true;
  }

  // ==================== DOWNLOADED AUDIO ASSETS ====================

  String? getDownloadedAssetPath(String assetKey) {
    final rows = _db.select(
      'SELECT local_path FROM downloaded_assets WHERE asset_key = ? LIMIT 1;',
      [assetKey],
    );
    if (rows.isEmpty) return null;
    final path = rows.first['local_path'] as String;
    if (File(path).existsSync()) return path;
    _db.execute('DELETE FROM downloaded_assets WHERE asset_key = ?;', [assetKey]);
    return null;
  }

  void registerDownloadedAsset({
    required String assetKey,
    required String assetType,
    required String localPath,
    required int sizeBytes,
  }) {
    _db.execute(
      '''
      INSERT OR REPLACE INTO downloaded_assets (asset_key, asset_type, local_path, size_bytes)
      VALUES (?, ?, ?, ?);
      ''',
      [assetKey, assetType, localPath, sizeBytes],
    );
  }

  List<Map<String, Object?>> getAllDownloadedAssets() {
    return _db
        .select('SELECT * FROM downloaded_assets ORDER BY asset_key ASC;')
        .toList();
  }

  /// Returns true if all ayahs of [surahId] are cached offline for [reciterId].
  bool isSurahDownloaded(String reciterId, int surahId, int ayahCount) {
    final s = surahId.toString().padLeft(3, '0');
    final rows = _db.select(
      "SELECT COUNT(*) AS c FROM downloaded_assets WHERE asset_type = 'audio' AND asset_key LIKE ?;",
      ['audio:$reciterId:$s%'],
    );
    final count = rows.first['c'] as int? ?? 0;
    return ayahCount > 0 && count >= ayahCount;
  }
}
