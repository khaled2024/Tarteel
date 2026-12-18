import 'dart:math' as math;
import 'package:flutter/foundation.dart';

@immutable
class BookmarkEntity {
  final int id;
  final String type; // 'ayah' | 'dhikr'
  final int refId;
  final int surahId;
  final int ayahNumber;
  final int pageNumber;
  final String label;
  final bool isRibbon;
  final DateTime createdAt;

  const BookmarkEntity({
    required this.id,
    required this.type,
    required this.refId,
    required this.surahId,
    required this.ayahNumber,
    required this.pageNumber,
    required this.label,
    required this.isRibbon,
    required this.createdAt,
  });

  factory BookmarkEntity.fromRow(Map<String, Object?> row) {
    return BookmarkEntity(
      id: row['id'] as int,
      type: row['type'] as String,
      refId: row['ref_id'] as int,
      surahId: row['surah_id'] as int? ?? 1,
      ayahNumber: row['ayah_number'] as int? ?? 1,
      pageNumber: row['page_number'] as int? ?? 1,
      label: row['label'] as String? ?? '',
      isRibbon: (row['is_ribbon'] as int? ?? 0) == 1,
      createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

@immutable
class AyahReflectionEntity {
  final int id;
  final int ayahId;
  final int surahId;
  final int ayahNumber;
  final String surahNameAr;
  final String ayahSnippet;
  final String noteText;
  final DateTime updatedAt;

  const AyahReflectionEntity({
    required this.id,
    required this.ayahId,
    required this.surahId,
    required this.ayahNumber,
    required this.surahNameAr,
    required this.ayahSnippet,
    required this.noteText,
    required this.updatedAt,
  });

  factory AyahReflectionEntity.fromRow(Map<String, Object?> row) {
    return AyahReflectionEntity(
      id: row['id'] as int,
      ayahId: row['ayah_id'] as int,
      surahId: row['surah_id'] as int? ?? 1,
      ayahNumber: row['ayah_number'] as int? ?? 1,
      surahNameAr: row['surah_name_ar'] as String? ?? '',
      ayahSnippet: row['ayah_snippet'] as String? ?? '',
      noteText: row['note_text'] as String,
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

@immutable
class PersonalDuaEntity {
  final int id;
  final String title;
  final String body;
  final String category;
  final bool isPinned;
  final DateTime createdAt;

  const PersonalDuaEntity({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.isPinned,
    required this.createdAt,
  });

  factory PersonalDuaEntity.fromRow(Map<String, Object?> row) {
    return PersonalDuaEntity(
      id: row['id'] as int,
      title: row['title'] as String,
      body: row['body'] as String,
      category: row['category'] as String? ?? 'عام',
      isPinned: (row['is_pinned'] as int? ?? 0) == 1,
      createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

@immutable
class PrayingForPersonEntity {
  final int id;
  final String personName;
  final String duaNote;
  final String status; // 'living' | 'deceased'
  final bool remindInBestTimes;

  const PrayingForPersonEntity({
    required this.id,
    required this.personName,
    required this.duaNote,
    required this.status,
    required this.remindInBestTimes,
  });

  bool get isDeceased => status == 'deceased';

  factory PrayingForPersonEntity.fromRow(Map<String, Object?> row) {
    return PrayingForPersonEntity(
      id: row['id'] as int,
      personName: row['person_name'] as String,
      duaNote: row['dua_note'] as String,
      status: row['status'] as String? ?? 'living',
      remindInBestTimes: (row['remind_in_best_times'] as int? ?? 1) == 1,
    );
  }
}

/// Anti-Guilt Adaptive Khatmah model (الختمة المرنة بدون تأنيب ضمير).
/// Never shows red "overdue" alerts; dynamically adapts remaining pages across remaining days.
@immutable
class KhatmahPlanEntity {
  static const int totalMushafPages = 604;

  final int id;
  final String title;
  final int targetDays;
  final DateTime startDate;
  final int currentPage;
  final bool isActive;

  const KhatmahPlanEntity({
    required this.id,
    required this.title,
    required this.targetDays,
    required this.startDate,
    required this.currentPage,
    required this.isActive,
  });

  int get completedPages => (currentPage - 1).clamp(0, totalMushafPages);
  int get remainingPages => (totalMushafPages - completedPages).clamp(0, totalMushafPages);
  double get progress => (completedPages / totalMushafPages).clamp(0.0, 1.0);

  int remainingDaysAt(DateTime now) {
    final startDay = DateTime(startDate.year, startDate.month, startDate.day);
    final today = DateTime(now.year, now.month, now.day);
    final elapsed = today.difference(startDay).inDays;
    return math.max(1, targetDays - elapsed);
  }

  /// Gentle adaptive daily pages target: spreads remaining pages smoothly without guilt.
  int adaptiveDailyPagesAt(DateTime now) {
    if (remainingPages == 0) return 0;
    final remDays = remainingDaysAt(now);
    return (remainingPages / remDays).ceil().clamp(1, totalMushafPages);
  }

  /// Calm encouraging message instead of red streak penalties.
  String calmGuidanceMessage(DateTime now) {
    if (remainingPages == 0) {
      return 'تقبّل الله ختمتك المباركة وجعل القرآن شفيعاً ونوراً لك.';
    }
    final daily = adaptiveDailyPagesAt(now);
    final originalDaily = (totalMushafPages / math.max(1, targetDays)).ceil();
    if (daily <= originalDaily + 2) {
      return 'وردك اليومي الهادئ: $daily صفحات — خطوات ثابتة مباركة.';
    }
    return 'وزّعنا الصفحات المتبقية بلطف ($daily صفحة يومياً)، أو يمكنك تمديد المدة براحة تامة.';
  }

  factory KhatmahPlanEntity.fromRow(Map<String, Object?> row) {
    return KhatmahPlanEntity(
      id: row['id'] as int,
      title: row['title'] as String? ?? 'ختمتي الهادئة',
      targetDays: row['target_days'] as int,
      startDate: DateTime.tryParse(row['start_date'] as String? ?? '') ??
          DateTime.now(),
      currentPage: row['current_page'] as int,
      isActive: (row['is_active'] as int? ?? 1) == 1,
    );
  }
}

@immutable
class DailySpiritualLogEntity {
  final String dateKey; // YYYY-MM-DD
  final int pagesRead;
  final int adhkarCompletedCount;
  final int microSessionsCount;

  const DailySpiritualLogEntity({
    required this.dateKey,
    required this.pagesRead,
    required this.adhkarCompletedCount,
    required this.microSessionsCount,
  });

  int get totalActivityScore =>
      pagesRead + (adhkarCompletedCount * 2) + microSessionsCount;

  /// Calm intensity level (0..4) for the Calm Spiritual Heatmap.
  int get intensityLevel {
    final s = totalActivityScore;
    if (s <= 0) return 0;
    if (s <= 2) return 1;
    if (s <= 6) return 2;
    if (s <= 12) return 3;
    return 4;
  }

  factory DailySpiritualLogEntity.fromRow(Map<String, Object?> row) {
    return DailySpiritualLogEntity(
      dateKey: row['date_key'] as String,
      pagesRead: row['pages_read'] as int? ?? 0,
      adhkarCompletedCount: row['adhkar_completed_count'] as int? ?? 0,
      microSessionsCount: row['micro_sessions_count'] as int? ?? 0,
    );
  }
}

@immutable
class FastingLogEntity {
  final int id;
  final String dateKey; // YYYY-MM-DD
  final String type; // 'sunnah' | 'qadaa'
  final String note;

  const FastingLogEntity({
    required this.id,
    required this.dateKey,
    required this.type,
    required this.note,
  });

  factory FastingLogEntity.fromRow(Map<String, Object?> row) {
    return FastingLogEntity(
      id: row['id'] as int,
      dateKey: row['date_key'] as String,
      type: row['type'] as String,
      note: row['note'] as String? ?? '',
    );
  }
}
