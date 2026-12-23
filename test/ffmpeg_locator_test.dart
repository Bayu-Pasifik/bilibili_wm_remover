import 'dart:io';

import 'package:bilibili_wm_remover/services/ffmpeg_locator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('wm_loc'));
  tearDown(() => temp.deleteSync(recursive: true));

  FfmpegLocator locator(Map<String, String> env) => FfmpegLocator(
    settingsFile: File(p.join(temp.path, 'settings.json')),
    environment: env,
  );

  test('folder tanpa ffmpeg menghasilkan null', () async {
    expect(await locator({'PATH': temp.path}).locate(), isNull);
  });

  test('menemukan lewat PATH lalu mengingat folder', () async {
    final found = await locator(Platform.environment).locate();
    if (found == null) {
      markTestSkipped('ffmpeg tidak terpasang');
      return;
    }
    await locator(const {}).saveDirectory(found.directory);
    expect((await locator(const {}).locate())?.ffmpeg, found.ffmpeg);
  });
}
