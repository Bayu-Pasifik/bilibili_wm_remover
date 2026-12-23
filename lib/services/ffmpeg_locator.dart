import 'dart:io';

import 'package:path/path.dart' as p;

import 'settings_store.dart';

class FfmpegTools {
  const FfmpegTools(this.ffmpeg, this.ffprobe);

  final String ffmpeg;
  final String ffprobe;

  String get directory => p.dirname(ffmpeg);
}

/// Mencari ffmpeg: folder tersimpan, lalu `PATH`.
class FfmpegLocator {
  FfmpegLocator({File? settingsFile, Map<String, String>? environment})
    : environment = environment ?? Platform.environment,
      settings = SettingsStore(settingsFile ?? SettingsStore.defaultFile());

  final SettingsStore settings;
  final Map<String, String> environment;

  Future<FfmpegTools?> locate() async {
    final saved = settings.read()['ffmpegDir'];
    final path = environment['PATH'] ?? environment['Path'] ?? '';
    final dirs = [
      if (saved is String) saved,
      ...path.split(Platform.isWindows ? ';' : ':'),
    ];
    for (final dir in dirs) {
      if (dir.trim().isEmpty) continue;
      final tools = await inDirectory(dir.trim());
      if (tools != null) return tools;
    }
    return null;
  }

  /// `null` jika folder tidak berisi ffmpeg dan ffprobe yang bisa dijalankan.
  Future<FfmpegTools?> inDirectory(String dir) async {
    final ext = Platform.isWindows ? '.exe' : '';
    final ffmpeg = p.join(dir, 'ffmpeg$ext');
    final ffprobe = p.join(dir, 'ffprobe$ext');
    for (final exe in [ffmpeg, ffprobe]) {
      try {
        if (!await File(exe).exists()) return null;
        final result = await Process.run(exe, ['-version']);
        if (result.exitCode != 0) return null;
      } on IOException {
        return null;
      }
    }
    return FfmpegTools(ffmpeg, ffprobe);
  }

  void saveDirectory(String dir) => settings.update({'ffmpegDir': dir});
}
