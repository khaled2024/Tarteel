import 'dart:io';
import 'package:dio/dio.dart';

Future<void> main() async {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 40),
    ),
  );

  final fontsDir = Directory('assets/fonts');
  if (!fontsDir.existsSync()) {
    fontsDir.createSync(recursive: true);
  }

  final fontSources = <String, List<String>>{
    'IBMPlexSansArabic-Regular.ttf': [
      'https://raw.githubusercontent.com/google/fonts/main/ofl/ibmplexsansarabic/IBMPlexSansArabic-Regular.ttf',
    ],
    'IBMPlexSansArabic-Medium.ttf': [
      'https://raw.githubusercontent.com/google/fonts/main/ofl/ibmplexsansarabic/IBMPlexSansArabic-Medium.ttf',
    ],
    'IBMPlexSansArabic-SemiBold.ttf': [
      'https://raw.githubusercontent.com/google/fonts/main/ofl/ibmplexsansarabic/IBMPlexSansArabic-SemiBold.ttf',
    ],
    'IBMPlexSansArabic-Bold.ttf': [
      'https://raw.githubusercontent.com/google/fonts/main/ofl/ibmplexsansarabic/IBMPlexSansArabic-Bold.ttf',
    ],
    'AmiriQuran-Regular.ttf': [
      'https://raw.githubusercontent.com/google/fonts/main/ofl/amiriquran/AmiriQuran-Regular.ttf',
      'https://raw.githubusercontent.com/alerque/amiri/main/AmiriQuran.ttf',
    ],
  };

  for (final entry in fontSources.entries) {
    final target = File('assets/fonts/${entry.key}');
    if (target.existsSync() && target.lengthSync() > 10000) {
      stdout.writeln('Already exists: ${entry.key} (${target.lengthSync()} bytes)');
      continue;
    }

    var downloaded = false;
    for (final url in entry.value) {
      try {
        stdout.writeln('Downloading ${entry.key} from $url ...');
        await dio.download(url, target.path);
        if (target.existsSync() && target.lengthSync() > 10000) {
          stdout.writeln('Saved ${entry.key} (${target.lengthSync()} bytes)');
          downloaded = true;
          break;
        }
      } catch (e) {
        stderr.writeln('Attempt failed for $url: $e');
      }
    }
    if (!downloaded) {
      stderr.writeln('ERROR: Failed to download ${entry.key}');
      exit(1);
    }
  }

  stdout.writeln('All Arabic UI & Quranic fonts downloaded successfully.');
}
