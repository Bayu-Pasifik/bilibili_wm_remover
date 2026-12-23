import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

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
      settingsFile = settingsFile ?? _defaultSettingsFile();

  final File settingsFile;
  final Map<String, String> environment;

  static File _defaultSettingsFile() {
    final base =
        Platform.environment['APPDATA'] ?? Directory.systemTemp.path;
    return File(p.join(base, 'bilibili_wm_remover', 'settings.json'));
  }

  Future<FfmpegTools?> locate() async {
    final saved = await _savedDirectory();
    final path = environment['PATH'] ?? environment['Path'] ?? '';
    final dirs = [
      ?saved,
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

  Future<void> saveDirectory(String dir) async {
    await settingsFile.parent.create(recursive: true);
    await settingsFile.writeAsString(jsonEncode({'ffmpegDir': dir}));
  }

  Future<String?> _savedDirectory() async {
    try {
      final data = jsonDecode(await settingsFile.readAsString());
      return (data as Map)['ffmpegDir'] as String?;
    } catch (_) {
      return null; // belum ada atau rusak: abaikan
    }
  }
}
