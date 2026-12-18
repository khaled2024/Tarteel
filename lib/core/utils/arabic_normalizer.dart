/// Arabic text normalization and search query tokenizer for Tarteel.
///
/// Follows Blueprint Pro-Tip #3:
/// - Strips Arabic diacritics (tashkeel), Quranic stop marks, and tatweel.
/// - Normalizes Alef variants (أ / إ / آ / ٱ -> ا).
/// - Normalizes Ta Marbuta (ة -> ه), Alef Maqsura (ى -> ي), and Waw/Ya hamza.
/// - Converts Eastern Arabic numerals (٠-٩) to Western digits (0-9) for quick
///   page/surah/ayah jump parsing.
class ArabicNormalizer {
  const ArabicNormalizer._();

  static final RegExp _diacriticsAndMarks = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED\u0640]',
  );

  static final RegExp _alefVariants = RegExp(r'[أإآٱٲٳٵ]');
  static final RegExp _whitespace = RegExp(r'\s+');

  /// Normalizes Arabic text for FTS5 indexing and diacritic-insensitive search.
  static String normalize(String input) {
    if (input.isEmpty) return '';

    var result = input
        .replaceAll('\u0671', 'ا') // Alef Wasla
        .replaceAll(_diacriticsAndMarks, '')
        .replaceAll(_alefVariants, 'ا')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('۞', '')
        .replaceAll('۩', '');

    result = normalizeDigits(result);
    result = result.replaceAll(_whitespace, ' ').trim();
    return result;
  }

  /// Strips only tashkeel while keeping original hamza/orthography intact.
  static String stripTashkeel(String input) {
    if (input.isEmpty) return '';
    return input.replaceAll(_diacriticsAndMarks, '').trim();
  }

  /// Converts Arabic-Indic digits (٠١٢٣٤٥٦٧٨٩) to ASCII (0123456789).
  static String normalizeDigits(String input) {
    const eastern = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var out = input;
    for (var i = 0; i < eastern.length; i++) {
      out = out.replaceAll(eastern[i], '$i');
    }
    return out;
  }

  /// Converts ASCII digits to Eastern Arabic numerals for elegant Arabic UI display.
  static String toArabicDigits(Object value) {
    const eastern = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    final str = value.toString();
    final buffer = StringBuffer();
    for (final codeUnit in str.codeUnits) {
      if (codeUnit >= 48 && codeUnit <= 57) {
        buffer.write(eastern[codeUnit - 48]);
      } else {
        buffer.writeCharCode(codeUnit);
      }
    }
    return buffer.toString();
  }

  /// Builds a safe SQLite FTS5 prefix match query from user input.
  /// Example: "الحمد لله" -> `"الحمد"* AND "لله"*`
  static String toFts5Query(String rawQuery) {
    final clean = normalize(rawQuery)
        .replaceAll(RegExp(r'[^\u0621-\u064A0-9a-zA-Z\s]'), ' ')
        .replaceAll(_whitespace, ' ')
        .trim();
    if (clean.isEmpty) return '';

    final tokens = clean
        .split(' ')
        .where((token) => token.trim().isNotEmpty)
        .map((token) => '"$token"*')
        .toList();
    return tokens.join(' AND ');
  }
}
