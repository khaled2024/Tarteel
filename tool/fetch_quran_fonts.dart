import 'dart:io';
import 'package:dio/dio.dart';

/// Optional Mushaf-grade Quran fonts. Each entry tries several mirrors;
/// failures are non-fatal so the app always keeps its bundled Amiri Quran font.
Future<void> main() async {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 60),
      followRedirects: true,
    ),
  );

  final fonts = <String, List<String>>{
    'KFGQPCHafs.ttf': [
      'https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs/font/hafs.18.ttf',
      'https://raw.githubusercontent.com/quran/quran.com-frontend-next/production/public/fonts/quran/hafs/uthmanic_hafs/UthmanicHafs1Ver18.ttf',
      'https://raw.githubusercontent.com/quran/quran.com-frontend-next/master/public/fonts/quran/hafs/uthmanic_hafs/UthmanicHafs1Ver18.ttf',
      'https://raw.githubusercontent.com/mustafa0x/qpc-fonts/master/UthmanicHafs1Ver18.ttf',
    ],
    'ScheherazadeNew-Regular.ttf': [
      'https://raw.githubusercontent.com/google/fonts/main/ofl/scheherazadenew/ScheherazadeNew-Regular.ttf',
    ],
    'ScheherazadeNew-Bold.ttf': [
      'https://raw.githubusercontent.com/google/fonts/main/ofl/scheherazadenew/ScheherazadeNew-Bold.ttf',
    ],
  };

  for (final entry in fonts.entries) {
    final target = File('assets/fonts/${entry.key}');
    if (target.existsSync() && target.lengthSync() > 20000) {
      stdout.writeln('EXISTS ${entry.key} (${target.lengthSync()} bytes)');
      continue;
    }
    var ok = false;
    for (final url in entry.value) {
      try {
        final resp = await dio.get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
        );
        final bytes = resp.data ?? const <int>[];
        // TTF/OTF magic: 0x00010000, 'OTTO', or 'true'
        final isFont = bytes.length > 20000 &&
            ((bytes[0] == 0x00 && bytes[1] == 0x01) ||
                (bytes[0] == 0x4F && bytes[1] == 0x54) ||
                (bytes[0] == 0x74 && bytes[1] == 0x72));
        if (isFont) {
          await target.writeAsBytes(bytes, flush: true);
          stdout.writeln('OK ${entry.key} <- $url (${bytes.length} bytes)');
          ok = true;
          break;
        }
        stdout.writeln('SKIP (not a font) $url');
      } catch (e) {
        stdout.writeln('FAIL $url');
      }
    }
    if (!ok) stdout.writeln('MISSING ${entry.key}');
  }
}
