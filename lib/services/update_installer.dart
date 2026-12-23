import 'dart:io';

import 'package:path/path.dart' as p;

import 'update_service.dart';

/// Skrip pembantu: menunggu aplikasi tertutup, mencadangkan, menyalin versi
/// baru, mengembalikan cadangan jika gagal, lalu membuka aplikasi lagi.
/// File lain di folder aplikasi tidak disentuh.
const _script = r'''
param([int]$AppId, [string]$Source, [string]$Target, [string]$Exe,
      [string]$Backup, [string]$Log)
$ErrorActionPreference = 'Stop'
try {
  Wait-Process -Id $AppId -Timeout 60 -ErrorAction SilentlyContinue
  if (Get-Process -Id $AppId -ErrorAction SilentlyContinue) {
    throw 'Aplikasi belum tertutup.'
  }
  New-Item -ItemType Directory -Force -Path $Backup | Out-Null
  $items = Get-ChildItem -LiteralPath $Source
  foreach ($item in $items) {
    $old = Join-Path $Target $item.Name
    if (Test-Path -LiteralPath $old) {
      Copy-Item -LiteralPath $old -Destination $Backup -Recurse -Force
    }
  }
  try {
    foreach ($item in $items) {
      for ($try = 1; ; $try++) {
        try {
          Copy-Item -LiteralPath $item.FullName -Destination $Target -Recurse -Force
          break
        } catch {
          if ($try -ge 10) { throw }
          Start-Sleep -Milliseconds 500
        }
      }
    }
    'OK' | Set-Content -LiteralPath $Log
  } catch {
    Get-ChildItem -LiteralPath $Backup | ForEach-Object {
      Copy-Item -LiteralPath $_.FullName -Destination $Target -Recurse -Force
    }
    throw
  }
} catch {
  "GAGAL: $_" | Set-Content -LiteralPath $Log
} finally {
  if ($Exe) { Start-Process -FilePath $Exe -WorkingDirectory $Target }
}
''';

class UpdateInstaller {
  UpdateInstaller({String? executable})
    : executable = executable ?? Platform.resolvedExecutable;

  final String executable;

  String get installDir => p.dirname(executable);

  bool get canWrite {
    try {
      final probe = File(p.join(installDir, '.update_probe'))
        ..writeAsStringSync('x');
      probe.deleteSync();
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// Ekstrak [zip] lalu siapkan skrip di [work]. Mengembalikan argumen
  /// PowerShell untuk menjalankan pemasangan.
  Future<List<String>> prepare(
    File zip,
    Directory work, {
    required int appId,
    bool restart = true,
  }) async {
    final source = p.join(work.path, 'new');
    String quote(String text) => "'${text.replaceAll("'", "''")}'";
    final result = await Process.run('powershell', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      'Expand-Archive -LiteralPath ${quote(zip.path)} '
          '-DestinationPath ${quote(source)} -Force',
    ]);
    if (result.exitCode != 0 ||
        !File(p.join(source, p.basename(executable))).existsSync()) {
      throw const UpdateException('Paket update rusak atau tidak lengkap.');
    }
    final script = File(p.join(work.path, 'install.ps1'));
    await script.writeAsString(_script);
    return [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-WindowStyle',
      'Hidden',
      '-File',
      script.path,
      '-AppId',
      '$appId',
      '-Source',
      source,
      '-Target',
      installDir,
      '-Exe',
      restart ? executable : '',
      '-Backup',
      p.join(work.path, 'backup'),
      '-Log',
      p.join(work.path, 'install.log'),
    ];
  }

  /// Proses anak tetap hidup setelah aplikasi ditutup. Mode `detached` tidak
  /// dipakai: PowerShell tanpa konsol tidak menjalankan skripnya.
  Future<void> launch(List<String> arguments) async {
    final process = await Process.start('powershell', arguments);
    await process.stdin.close();
  }
}
