import 'dart:io';

import 'package:bilibili_wm_remover/models/video_job.dart';
import 'package:bilibili_wm_remover/models/wm_region.dart';
import 'package:bilibili_wm_remover/services/ffmpeg_locator.dart';
import 'package:bilibili_wm_remover/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'helpers.dart';

void main() {
  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('wm own '));
  tearDown(() => temp.deleteSync(recursive: true));

  test('kotak khusus tidak mengubah kotak bersama', () async {
    final a = VideoJob('a.mp4');
    final b = VideoJob('b.mp4');
    final controller = AppController()..jobs.addAll([a, b]);
    controller.selected = a;

    controller
      ..setOwnRegions(true)
      ..applyPreset(WmRegion.topLeft);
    expect(a.ownRegions!.single, WmRegion.topLeft);
    expect(controller.sharedRegions.single, WmRegion.topRight);

    controller.selected = b;
    expect(controller.regions.single, WmRegion.topRight);

    controller.selected = a;
    controller.setOwnRegions(false);
    expect(controller.regions.single, WmRegion.topRight);
  });

  test('tiap video diproses dengan kotaknya sendiri', () async {
    final tools = await findTools();
    if (tools == null) return markTestSkipped('ffmpeg tidak terpasang');
    final controller = AppController(
      locator: FfmpegLocator(
        settingsFile: File(p.join(temp.path, 'settings.json')),
      ),
    );
    addTearDown(controller.dispose);
    await controller.init();
    await controller.addFiles([
      await makeVideo(tools, temp.path, name: 'a.mp4'),
      await makeVideo(tools, temp.path, name: 'b.mp4'),
    ]);
    // Watermark uji ada di kanan atas; video kedua sengaja menambal kiri bawah.
    controller.applyPreset(const WmRegion(0.78, 0, 0.2, 0.15));
    await controller.select(controller.jobs.last);
    controller
      ..setOwnRegions(true)
      ..applyPreset(const WmRegion(0.05, 0.8, 0.2, 0.1));
    await controller.start();

    Future<int> watermarkRed(String video) async {
      final result = await Process.run(tools.ffmpeg, [
        '-loglevel',
        'error',
        '-i',
        video,
        '-frames:v',
        '1',
        '-vf',
        'crop=2:2:283:17',
        '-f',
        'rawvideo',
        '-pix_fmt',
        'rgb24',
        '-',
      ], stdoutEncoding: null);
      return (result.stdout as List<int>).first;
    }

    expect(await watermarkRed(controller.jobs.first.outputPath!), lessThan(80));
    expect(
      await watermarkRed(controller.jobs.last.outputPath!),
      greaterThan(200),
    );
  });
}
