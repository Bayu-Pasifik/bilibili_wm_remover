import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// `settings.json` bersama: setiap tulis hanya mengganti kunci yang diberikan.
class SettingsStore {
  SettingsStore(this.file);

  final File file;

  static File defaultFile() {
    final base = Platform.environment['APPDATA'] ?? Directory.systemTemp.path;
    return File(p.join(base, 'bilibili_wm_remover', 'settings.json'));
  }

  /// Kosong jika file belum ada atau rusak.
  Map<String, dynamic> read() {
    try {
      return Map<String, dynamic>.from(
        jsonDecode(file.readAsStringSync()) as Map,
      );
    } catch (_) {
      return {};
    }
  }

  /// Nilai `null` menghapus kunci.
  void update(Map<String, Object?> changes) {
    final data = read()..addAll(changes);
    data.removeWhere((_, value) => value == null);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(jsonEncode(data));
  }
}
