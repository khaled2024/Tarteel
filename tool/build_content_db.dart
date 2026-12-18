import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:tarteel/core/utils/arabic_normalizer.dart';

import 'seed_data/adhkar_and_duas_seed.dart';
import 'seed_data/names_hadiths_topics_seed.dart';
import 'seed_data/surah_themes_seed.dart';

Future<void> main() async {
  final stopwatch = Stopwatch()..start();
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 90),
    ),
  );

  stdout.writeln('1/4 Fetching verified Uthmani & Simple-Clean Imlai Quran (Tanzil)...');
  final uthmaniJson = await _fetchJsonWithCache(
    dio,
    url: 'https://api.alquran.cloud/v1/quran/quran-uthmani',
    cachePath: '.dart_tool/quran_cache/quran_uthmani.json',
  );
  final imlaiJson = await _fetchJsonWithCache(
    dio,
    url: 'https://api.alquran.cloud/v1/quran/quran-simple-clean',
    cachePath: '.dart_tool/quran_cache/quran_simple_clean.json',
  );

  stdout.writeln('2/4 Fetching verified Offline Tafsir Al-Muyassar...');
  final tafsirJson = await _fetchJsonWithCache(
    dio,
    url: 'https://api.alquran.cloud/v1/quran/ar.muyassar',
    cachePath: '.dart_tool/quran_cache/tafsir_muyassar.json',
  );

  stdout.writeln('   + Fetching official KFGQPC Hafs (Madinah Mushaf v18) text & pagination...');
  final hafsFile = File('.dart_tool/quran_cache/hafs_v18.json');
  if (!hafsFile.existsSync() || hafsFile.lengthSync() < 1000000) {
    hafsFile.parent.createSync(recursive: true);
    await dio.download(
      'https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs/data/hafsData_v18.json',
      hafsFile.path,
    );
  }
  final hafsList = (jsonDecode(hafsFile.readAsStringSync()) as List<dynamic>)
      .cast<Map<String, dynamic>>();
  final hafsLookup = <String, Map<String, dynamic>>{
    for (final h in hafsList) '${h['sora']}:${h['aya_no']}': h,
  };
  if (hafsLookup.length != 6236) {
    throw StateError('Expected 6236 KFGQPC ayahs, got ${hafsLookup.length}');
  }

  final uthmaniSurahs =
      ((uthmaniJson['data'] as Map<String, dynamic>)['surahs'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
  final imlaiSurahs =
      ((imlaiJson['data'] as Map<String, dynamic>)['surahs'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
  final tafsirSurahs =
      ((tafsirJson['data'] as Map<String, dynamic>)['surahs'] as List<dynamic>)
          .cast<Map<String, dynamic>>();

  if (uthmaniSurahs.length != 114 || tafsirSurahs.length != 114) {
    throw StateError(
      'Expected 114 surahs, got uthmani=${uthmaniSurahs.length}, tafsir=${tafsirSurahs.length}',
    );
  }

  final dbFile = File('assets/db/content.db');
  if (!dbFile.parent.existsSync()) {
    dbFile.parent.createSync(recursive: true);
  }
  if (dbFile.existsSync()) {
    dbFile.deleteSync();
  }

  stdout.writeln('3/4 Building assets/db/content.db with FTS5 index...');
  final db = sqlite3.open(dbFile.path);

  try {
    db.execute('PRAGMA journal_mode = OFF;');
    db.execute('PRAGMA synchronous = OFF;');

    db.execute('''
      CREATE TABLE meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );

      CREATE TABLE surahs (
        id INTEGER PRIMARY KEY,
        name_ar TEXT NOT NULL,
        name_clean TEXT NOT NULL,
        name_en TEXT NOT NULL,
        revelation_type TEXT NOT NULL,
        ayah_count INTEGER NOT NULL,
        start_page INTEGER NOT NULL,
        core_theme_summary TEXT NOT NULL
      );

      CREATE TABLE ayahs (
        id INTEGER PRIMARY KEY,
        surah_id INTEGER NOT NULL,
        ayah_number INTEGER NOT NULL,
        page_number INTEGER NOT NULL,
        juz_number INTEGER NOT NULL,
        hizb_quarter INTEGER NOT NULL,
        sajdah INTEGER NOT NULL DEFAULT 0,
        text_uthmani TEXT NOT NULL,
        text_hafs TEXT NOT NULL,
        line_start INTEGER NOT NULL DEFAULT 0,
        line_end INTEGER NOT NULL DEFAULT 0,
        text_clean TEXT NOT NULL,
        tafsir_muyassar TEXT NOT NULL,
        FOREIGN KEY (surah_id) REFERENCES surahs(id)
      );

      CREATE INDEX idx_ayahs_surah ON ayahs(surah_id, ayah_number);
      CREATE INDEX idx_ayahs_page ON ayahs(page_number);
      CREATE INDEX idx_ayahs_juz ON ayahs(juz_number);

      CREATE VIRTUAL TABLE ayahs_fts USING fts5(
        text_search,
        surah_name,
        tokenize='unicode61'
      );

      CREATE TABLE quran_topics (
        id INTEGER PRIMARY KEY,
        title TEXT NOT NULL,
        subtitle TEXT NOT NULL,
        icon_name TEXT NOT NULL
      );

      CREATE TABLE topic_ayahs (
        topic_id INTEGER NOT NULL,
        ayah_id INTEGER NOT NULL,
        sort_order INTEGER NOT NULL,
        PRIMARY KEY (topic_id, ayah_id)
      );

      CREATE TABLE word_meanings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ayah_id INTEGER NOT NULL,
        surah_id INTEGER NOT NULL,
        ayah_number INTEGER NOT NULL,
        word_ar TEXT NOT NULL,
        word_clean TEXT NOT NULL,
        meaning_ar TEXT NOT NULL
      );

      CREATE INDEX idx_word_meanings_ayah ON word_meanings(ayah_id);

      CREATE TABLE adhkar_categories (
        id INTEGER PRIMARY KEY,
        slug TEXT NOT NULL UNIQUE,
        title TEXT NOT NULL,
        subtitle TEXT NOT NULL,
        time_context TEXT NOT NULL,
        season_tag TEXT NOT NULL,
        icon_name TEXT NOT NULL,
        sort_order INTEGER NOT NULL
      );

      CREATE TABLE adhkar_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL,
        text_ar TEXT NOT NULL,
        text_clean TEXT NOT NULL,
        repeat_count INTEGER NOT NULL,
        source TEXT NOT NULL,
        virtue TEXT NOT NULL,
        mood_tags TEXT NOT NULL,
        is_ruqyah INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES adhkar_categories(id)
      );

      CREATE INDEX idx_adhkar_category ON adhkar_items(category_id, sort_order);

      CREATE TABLE names_of_allah (
        id INTEGER PRIMARY KEY,
        name_ar TEXT NOT NULL,
        meaning TEXT NOT NULL,
        how_to_pray_with_it TEXT NOT NULL
      );

      CREATE TABLE hadiths (
        id INTEGER PRIMARY KEY,
        collection TEXT NOT NULL,
        title TEXT NOT NULL,
        text_ar TEXT NOT NULL,
        brief_explanation TEXT NOT NULL,
        source TEXT NOT NULL
      );
    ''');

    db.execute('BEGIN TRANSACTION;');

    db.execute(
      "INSERT INTO meta (key, value) VALUES ('content_version', '2026.1.0'), ('built_at', ?);",
      [DateTime.now().toUtc().toIso8601String()],
    );

    final insertSurah = db.prepare('''
      INSERT INTO surahs (
        id, name_ar, name_clean, name_en, revelation_type, ayah_count, start_page, core_theme_summary
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?);
    ''');

    final insertAyah = db.prepare('''
      INSERT INTO ayahs (
        id, surah_id, ayah_number, page_number, juz_number, hizb_quarter, sajdah,
        text_uthmani, text_hafs, line_start, line_end, text_clean, tafsir_muyassar
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
    ''');

    final insertFts = db.prepare('''
      INSERT INTO ayahs_fts (rowid, text_search, surah_name) VALUES (?, ?, ?);
    ''');

    final ayahIdLookup = <String, int>{};
    var totalAyahs = 0;

    for (var sIdx = 0; sIdx < 114; sIdx++) {
      final sUthmani = uthmaniSurahs[sIdx];
      final sImlai = imlaiSurahs[sIdx];
      final sTafsir = tafsirSurahs[sIdx];

      final surahId = sUthmani['number'] as int;
      final rawNameAr = (sUthmani['name'] as String).trim();
      final strippedPrefix = rawNameAr
          .replaceFirst(RegExp(r'^سُورَةُ\s*'), '')
          .replaceFirst(RegExp(r'^سورة\s*'), '')
          .trim();
      final shortNameAr = ArabicNormalizer.stripTashkeel(strippedPrefix)
          .replaceAll('\u0671', 'ا');
      final nameEn = (sUthmani['englishName'] as String).trim();
      final revType = (sUthmani['revelationType'] as String) == 'Meccan'
          ? 'مكية'
          : 'مدنية';

      final ayahsU = (sUthmani['ayahs'] as List<dynamic>).cast<Map<String, dynamic>>();
      final ayahsI = (sImlai['ayahs'] as List<dynamic>).cast<Map<String, dynamic>>();
      final ayahsT = (sTafsir['ayahs'] as List<dynamic>).cast<Map<String, dynamic>>();

      final startPage =
          (hafsLookup['$surahId:1']?['page'] as int?) ?? (ayahsU.first['page'] as int);
      final themeSummary = kSurahThemes[surahId] ??
          'سورة قرآنية عظيمة تهدي القلب إلى التوحيد وتزكية النفس.';

      insertSurah.execute([
        surahId,
        shortNameAr,
        ArabicNormalizer.normalize(shortNameAr),
        nameEn,
        revType,
        ayahsU.length,
        startPage,
        themeSummary,
      ]);

      for (var aIdx = 0; aIdx < ayahsU.length; aIdx++) {
        final aU = ayahsU[aIdx];
        final aI = ayahsI[aIdx];
        final aT = ayahsT[aIdx];

        final globalId = aU['number'] as int;
        final ayahNum = aU['numberInSurah'] as int;
        final hafs = hafsLookup['$surahId:$ayahNum'];
        final pageNum = (hafs?['page'] as int?) ?? (aU['page'] as int);
        final juzNum = (hafs?['jozz'] as int?) ?? (aU['juz'] as int);
        final textHafs = ((hafs?['aya_text'] as String?) ?? '').trim();
        final lineStart = (hafs?['line_start'] as int?) ?? 0;
        final lineEnd = (hafs?['line_end'] as int?) ?? 0;
        final hizbQuarter = aU['hizbQuarter'] as int;
        final sajdahField = aU['sajda'];
        final hasSajdah = (sajdahField is bool && sajdahField) || sajdahField is Map;

        var textUthmani = (aU['text'] as String).trim();
        var textImlai = (aI['text'] as String).trim();
        if (surahId != 1 && surahId != 9 && ayahNum == 1) {
          textUthmani = _stripLeadingBasmalah(textUthmani);
          textImlai = _stripLeadingBasmalah(textImlai);
        }

        final textClean = ArabicNormalizer.normalize(textImlai);
        final uthmaniClean = ArabicNormalizer.normalize(textUthmani);
        final combinedSearch = textClean == uthmaniClean
            ? textClean
            : '$textClean $uthmaniClean';
        final tafsirText = (aT['text'] as String).trim();

        insertAyah.execute([
          globalId,
          surahId,
          ayahNum,
          pageNum,
          juzNum,
          hizbQuarter,
          hasSajdah ? 1 : 0,
          textUthmani,
          textHafs.isEmpty ? textUthmani : textHafs,
          lineStart,
          lineEnd,
          textClean,
          tafsirText,
        ]);

        insertFts.execute([
          globalId,
          combinedSearch,
          ArabicNormalizer.normalize(shortNameAr),
        ]);

        ayahIdLookup['$surahId:$ayahNum'] = globalId;
        totalAyahs++;
      }
    }

    insertSurah.close();
    insertAyah.close();
    insertFts.close();

    // Seed Thematic Quran
    final insertTopic = db.prepare(
      'INSERT INTO quran_topics (id, title, subtitle, icon_name) VALUES (?, ?, ?, ?);',
    );
    final insertTopicAyah = db.prepare(
      'INSERT INTO topic_ayahs (topic_id, ayah_id, sort_order) VALUES (?, ?, ?);',
    );
    for (final topic in kSeedQuranTopics) {
      insertTopic.execute([topic.id, topic.title, topic.subtitle, topic.iconName]);
      var order = 1;
      for (final pair in topic.ayahs) {
        final ayahId = ayahIdLookup['${pair.$1}:${pair.$2}'];
        if (ayahId != null) {
          insertTopicAyah.execute([topic.id, ayahId, order++]);
        }
      }
    }
    insertTopic.close();
    insertTopicAyah.close();

    // Seed Tap-a-Word Meanings
    final insertWord = db.prepare('''
      INSERT INTO word_meanings (ayah_id, surah_id, ayah_number, word_ar, word_clean, meaning_ar)
      VALUES (?, ?, ?, ?, ?, ?);
    ''');
    for (final wm in kSeedWordMeanings) {
      final ayahId = ayahIdLookup['${wm.surahId}:${wm.ayahNumber}'];
      if (ayahId != null) {
        insertWord.execute([
          ayahId,
          wm.surahId,
          wm.ayahNumber,
          wm.wordAr,
          ArabicNormalizer.normalize(wm.wordAr),
          wm.meaningAr,
        ]);
      }
    }
    insertWord.close();

    // Seed Adhkar Categories & Items
    final insertCat = db.prepare('''
      INSERT INTO adhkar_categories (
        id, slug, title, subtitle, time_context, season_tag, icon_name, sort_order
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?);
    ''');
    for (final cat in kSeedAdhkarCategories) {
      insertCat.execute([
        cat.id,
        cat.slug,
        cat.title,
        cat.subtitle,
        cat.timeContext,
        cat.seasonTag,
        cat.iconName,
        cat.sortOrder,
      ]);
    }
    insertCat.close();

    final insertDhikr = db.prepare('''
      INSERT INTO adhkar_items (
        category_id, text_ar, text_clean, repeat_count, source, virtue, mood_tags, is_ruqyah, sort_order
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
    ''');
    for (final item in kSeedAdhkarItems) {
      insertDhikr.execute([
        item.categoryId,
        item.textAr,
        ArabicNormalizer.normalize(item.textAr),
        item.repeatCount,
        item.source,
        item.virtue,
        item.moodTags,
        item.isRuqyah ? 1 : 0,
        item.sortOrder,
      ]);
    }
    insertDhikr.close();

    // Seed 99 Names of Allah
    final insertName = db.prepare('''
      INSERT INTO names_of_allah (id, name_ar, meaning, how_to_pray_with_it)
      VALUES (?, ?, ?, ?);
    ''');
    for (final n in kSeedNamesOfAllah) {
      insertName.execute([n.id, n.nameAr, n.meaning, n.howToPrayWithIt]);
    }
    insertName.close();

    // Seed Nawawi & Daily Hadiths
    final insertHadith = db.prepare('''
      INSERT INTO hadiths (id, collection, title, text_ar, brief_explanation, source)
      VALUES (?, ?, ?, ?, ?, ?);
    ''');
    for (final h in kSeedHadiths) {
      insertHadith.execute([
        h.id,
        h.collection,
        h.title,
        h.textAr,
        h.briefExplanation,
        h.source,
      ]);
    }
    insertHadith.close();

    db.execute('COMMIT;');
    db.execute('ANALYZE;');
    db.execute('VACUUM;');

    // 4/4 Smoke verify FTS5 search speed & data integrity
    final searchWatch = Stopwatch()..start();
    final ftsQuery = ArabicNormalizer.toFts5Query('الحمد لله رب العالمين');
    final searchRows = db.select(
      'SELECT rowid FROM ayahs_fts WHERE ayahs_fts MATCH ? LIMIT 10;',
      [ftsQuery],
    );
    searchWatch.stop();

    final sizeMb = (dbFile.lengthSync() / (1024 * 1024)).toStringAsFixed(2);
    stdout.writeln('4/4 Database built & verified in ${stopwatch.elapsedMilliseconds}ms!');
    stdout.writeln('   - File: assets/db/content.db ($sizeMb MB)');
    stdout.writeln('   - Surahs: 114 | Ayahs: $totalAyahs');
    stdout.writeln('   - Adhkar items: ${kSeedAdhkarItems.length} across ${kSeedAdhkarCategories.length} categories');
    stdout.writeln('   - Names of Allah: ${kSeedNamesOfAllah.length} | Hadiths: ${kSeedHadiths.length}');
    stdout.writeln('   - FTS5 test query ("الحمد لله رب العالمين") matched ${searchRows.length} ayahs in ${searchWatch.elapsedMicroseconds}µs');
  } finally {
    db.close();
  }
}

Future<Map<String, dynamic>> _fetchJsonWithCache(
  Dio dio, {
  required String url,
  required String cachePath,
}) async {
  final file = File(cachePath);
  if (file.existsSync() && file.lengthSync() > 100000) {
    return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  }
  if (!file.parent.existsSync()) {
    file.parent.createSync(recursive: true);
  }
  final response = await dio.get<String>(
    url,
    options: Options(responseType: ResponseType.plain),
  );
  final body = response.data!;
  file.writeAsStringSync(body);
  return jsonDecode(body) as Map<String, dynamic>;
}

String _stripLeadingBasmalah(String text) {
  final words = text.split(' ');
  if (words.length > 4) {
    final firstFourNormalized = ArabicNormalizer.normalize(
      words.take(4).join(' '),
    );
    if (firstFourNormalized == 'بسم الله الرحمن الرحيم') {
      return words.skip(4).join(' ').trim();
    }
  }
  return text;
}
