import 'package:flutter/foundation.dart';

@immutable
class SurahEntity {
  final int id;
  final String nameAr;
  final String nameClean;
  final String nameEn;
  final String revelationType;
  final int ayahCount;
  final int startPage;
  final String coreThemeSummary;

  const SurahEntity({
    required this.id,
    required this.nameAr,
    required this.nameClean,
    required this.nameEn,
    required this.revelationType,
    required this.ayahCount,
    required this.startPage,
    required this.coreThemeSummary,
  });

  factory SurahEntity.fromRow(Map<String, Object?> row) {
    return SurahEntity(
      id: row['id'] as int,
      nameAr: row['name_ar'] as String,
      nameClean: row['name_clean'] as String,
      nameEn: row['name_en'] as String,
      revelationType: row['revelation_type'] as String,
      ayahCount: row['ayah_count'] as int,
      startPage: row['start_page'] as int,
      coreThemeSummary: row['core_theme_summary'] as String,
    );
  }
}

@immutable
class AyahEntity {
  final int id;
  final int surahId;
  final int ayahNumber;
  final int pageNumber;
  final int juzNumber;
  final int hizbQuarter;
  final bool hasSajdah;
  final String textUthmani;
  final String textHafs;
  final int lineStart;
  final int lineEnd;
  final String textClean;
  final String tafsirMuyassar;
  final String? surahNameAr;

  const AyahEntity({
    required this.id,
    required this.surahId,
    required this.ayahNumber,
    required this.pageNumber,
    required this.juzNumber,
    required this.hizbQuarter,
    required this.hasSajdah,
    required this.textUthmani,
    this.textHafs = '',
    this.lineStart = 0,
    this.lineEnd = 0,
    required this.textClean,
    required this.tafsirMuyassar,
    this.surahNameAr,
  });

  /// Returns official KFGQPC Hafs Mushaf text when available, falling back to Uthmani.
  String get mushafText => textHafs.isNotEmpty ? textHafs : textUthmani;

  factory AyahEntity.fromRow(Map<String, Object?> row) {
    final uthmani = row['text_uthmani'] as String;
    return AyahEntity(
      id: row['id'] as int,
      surahId: row['surah_id'] as int,
      ayahNumber: row['ayah_number'] as int,
      pageNumber: row['page_number'] as int,
      juzNumber: row['juz_number'] as int,
      hizbQuarter: row['hizb_quarter'] as int,
      hasSajdah: (row['sajdah'] as int? ?? 0) == 1,
      textUthmani: uthmani,
      textHafs: (row['text_hafs'] as String?) ?? uthmani,
      lineStart: row['line_start'] as int? ?? 0,
      lineEnd: row['line_end'] as int? ?? 0,
      textClean: row['text_clean'] as String,
      tafsirMuyassar: row['tafsir_muyassar'] as String,
      surahNameAr: row['surah_name_ar'] as String?,
    );
  }
}

@immutable
class QuranTopicEntity {
  final int id;
  final String title;
  final String subtitle;
  final String iconName;
  final int ayahCount;

  const QuranTopicEntity({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.iconName,
    required this.ayahCount,
  });
}

@immutable
class WordMeaningEntity {
  final int id;
  final int ayahId;
  final int surahId;
  final int ayahNumber;
  final String wordAr;
  final String wordClean;
  final String meaningAr;

  const WordMeaningEntity({
    required this.id,
    required this.ayahId,
    required this.surahId,
    required this.ayahNumber,
    required this.wordAr,
    required this.wordClean,
    required this.meaningAr,
  });

  factory WordMeaningEntity.fromRow(Map<String, Object?> row) {
    return WordMeaningEntity(
      id: row['id'] as int,
      ayahId: row['ayah_id'] as int,
      surahId: row['surah_id'] as int,
      ayahNumber: row['ayah_number'] as int,
      wordAr: row['word_ar'] as String,
      wordClean: row['word_clean'] as String,
      meaningAr: row['meaning_ar'] as String,
    );
  }
}

@immutable
class AdhkarCategoryEntity {
  final int id;
  final String slug;
  final String title;
  final String subtitle;
  final String timeContext;
  final String seasonTag;
  final String iconName;
  final int sortOrder;
  final int itemCount;

  const AdhkarCategoryEntity({
    required this.id,
    required this.slug,
    required this.title,
    required this.subtitle,
    required this.timeContext,
    required this.seasonTag,
    required this.iconName,
    required this.sortOrder,
    required this.itemCount,
  });
}

@immutable
class AdhkarItemEntity {
  final int id;
  final int categoryId;
  final String textAr;
  final String textClean;
  final int repeatCount;
  final String source;
  final String virtue;
  final List<String> moodTags;
  final bool isRuqyah;
  final int sortOrder;

  const AdhkarItemEntity({
    required this.id,
    required this.categoryId,
    required this.textAr,
    required this.textClean,
    required this.repeatCount,
    required this.source,
    required this.virtue,
    required this.moodTags,
    required this.isRuqyah,
    required this.sortOrder,
  });

  factory AdhkarItemEntity.fromRow(Map<String, Object?> row) {
    final rawMoods = (row['mood_tags'] as String? ?? '').trim();
    return AdhkarItemEntity(
      id: row['id'] as int,
      categoryId: row['category_id'] as int,
      textAr: row['text_ar'] as String,
      textClean: row['text_clean'] as String,
      repeatCount: row['repeat_count'] as int,
      source: row['source'] as String,
      virtue: row['virtue'] as String,
      moodTags: rawMoods.isEmpty
          ? const []
          : rawMoods.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
      isRuqyah: (row['is_ruqyah'] as int? ?? 0) == 1,
      sortOrder: row['sort_order'] as int,
    );
  }
}

@immutable
class NameOfAllahEntity {
  final int id;
  final String nameAr;
  final String meaning;
  final String howToPrayWithIt;

  const NameOfAllahEntity({
    required this.id,
    required this.nameAr,
    required this.meaning,
    required this.howToPrayWithIt,
  });

  factory NameOfAllahEntity.fromRow(Map<String, Object?> row) {
    return NameOfAllahEntity(
      id: row['id'] as int,
      nameAr: row['name_ar'] as String,
      meaning: row['meaning'] as String,
      howToPrayWithIt: row['how_to_pray_with_it'] as String,
    );
  }
}

@immutable
class HadithEntity {
  final int id;
  final String collection;
  final String title;
  final String textAr;
  final String briefExplanation;
  final String source;

  const HadithEntity({
    required this.id,
    required this.collection,
    required this.title,
    required this.textAr,
    required this.briefExplanation,
    required this.source,
  });

  factory HadithEntity.fromRow(Map<String, Object?> row) {
    return HadithEntity(
      id: row['id'] as int,
      collection: row['collection'] as String,
      title: row['title'] as String,
      textAr: row['text_ar'] as String,
      briefExplanation: row['brief_explanation'] as String,
      source: row['source'] as String,
    );
  }
}
