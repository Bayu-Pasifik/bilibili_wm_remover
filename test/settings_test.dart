import 'dart:io';

import 'package:bilibili_wm_remover/models/wm_region.dart';
import 'package:bilibili_wm_remover/services/ffmpeg_locator.dart';
import 'package:bilibili_wm_remover/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory temp;
  late File file;
  setUp(() {
    temp = Directory.systemTemp.createTempSync('wm_set');
    file = File(p.join(temp.path, 'settings.json'));
  });
  tearDown(() => temp.deleteSync(recursive: true));

  Future<AppController> open() async {
    final controller = AppController(
      locator: FfmpegLocator(settingsFile: file, environment: const {}),
    );
    await controller.init();
    return controller;
  }

  test('kotak, kualitas, dan folder hasil bertahan setelah dibuka', () async {
    final first = await open();
    first
      ..applyPreset(WmRegion.topLeft)
      ..addRegion()
      ..setCrf(23)
      ..setOutputDir(temp.path);
    first.locator.saveDirectory('C:/ffmpeg');

    final second = await open();
    expect(second.crf, 23);
    expect(second.outputDir, temp.path);
    expect(second.regions, hasLength(2));
    expect(second.regions.first.toJson(), WmRegion.topLeft.toJson());
    expect(second.locator.settings.read()['ffmpegDir'], 'C:/ffmpeg');

    second.setOutputDir(null);
    expect((await open()).outputDir, isNull);
  });

  test('preset bertahan, nama sama menimpa, bisa dihapus', () async {
    final first = await open();
    first
      ..savePreset('a')
      ..applyPreset(WmRegion.topLeft)
      ..savePreset('a')
      ..savePreset('b');

    final second = await open();
    expect([for (final item in second.presets) item.name], ['a', 'b']);
    expect(
      second.presets.first.regions.single.toJson(),
      WmRegion.topLeft.toJson(),
    );
    second.deletePreset('a');
    expect((await open()).presets.single.name, 'b');
  });

  test('isi rusak atau di luar batas diabaikan', () async {
    file.writeAsStringSync(
      '{"crf": 99, "outputDir": "Z:/tidak/ada", "regions": [[2,0,1,1], "x"]}',
    );
    final controller = await open();
    expect(controller.crf, 18);
    expect(controller.outputDir, isNull);
    expect(controller.regions.single, WmRegion.topRight);

    file.writeAsStringSync('bukan json');
    expect((await open()).crf, 18);
  });
}
