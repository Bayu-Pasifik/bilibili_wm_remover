import 'dart:io';

import 'package:bilibili_wm_remover/services/update_installer.dart';
import 'package:bilibili_wm_remover/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory temp;
  late Directory app;
  late Directory work;
  setUp(() {
    temp = Directory.systemTemp.createTempSync("wm ins 中文 it's ");
    app = Directory(p.join(temp.path, 'app'))..createSync();
    work = Directory(p.join(temp.path, 'work'))..createSync();
    File(p.join(app.path, 'app.exe')).writeAsStringSync('lama');
    File(p.join(app.path, 'catatan.txt')).writeAsStringSync('milik user');
  });
  tearDown(() => temp.deleteSync(recursive: true));

  Future<File> makeZip(String exeName) async {
    final pkg = Directory(p.join(temp.path, 'pkg', 'data'))
      ..createSync(recursive: true);
    File(p.join(pkg.parent.path, exeName)).writeAsStringSync('baru');
    File(p.join(pkg.path, 'a.bin')).writeAsStringSync('aset');
    final zip = p.join(temp.path, 'update.zip');
    final result = await Process.run(
      'powershell',
      [
        '-NoProfile',
        '-Command',
        r'Compress-Archive -Path (Join-Path $env:PKG "*") '
            r'-DestinationPath $env:ZIP',
      ],
      environment: {'PKG': pkg.parent.path, 'ZIP': zip},
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return File(zip);
  }

  String read(String name) => File(p.join(app.path, name)).readAsStringSync();

  UpdateInstaller installer() =>
      UpdateInstaller(executable: p.join(app.path, 'app.exe'));

  test('menunggu aplikasi tertutup lalu mengganti file', () async {
    final sleeper = await Process.start('powershell', [
      '-NoProfile',
      '-Command',
      'Start-Sleep 4',
    ]);
    final args = await installer().prepare(
      await makeZip('app.exe'),
      work,
      appId: sleeper.pid,
      restart: false,
    );
    // Lewat launch() seperti di aplikasi (proses anak).
    await installer().launch(args);

    final log = File(p.join(work.path, 'install.log'));
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(read('app.exe'), 'lama');
    for (var i = 0; i < 60 && !log.existsSync(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    await Future<void>.delayed(const Duration(seconds: 1));

    expect(log.readAsStringSync().trim(), 'OK');
    expect(read('app.exe'), 'baru');
    expect(read(p.join('data', 'a.bin')), 'aset');
    expect(read('catatan.txt'), 'milik user');
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('paket tanpa exe ditolak', () async {
    await expectLater(
      installer().prepare(await makeZip('lain.exe'), work, appId: 0),
      throwsA(isA<UpdateException>()),
    );
    expect(read('app.exe'), 'lama');
  });

  test('folder bisa ditulis', () {
    expect(installer().canWrite, isTrue);
  });
}
