import 'dart:io';

import 'package:bilibili_wm_remover/models/video_job.dart';
import 'package:bilibili_wm_remover/services/ffmpeg_locator.dart';
import 'package:bilibili_wm_remover/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'helpers.dart';

void main() {
  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('wm ctl '));
  tearDown(() => temp.deleteSync(recursive: true));

  test('batch 3 file, file rusak tidak menghentikan antrean', () async {
    final tools = await findTools();
    if (tools == null) return markTestSkipped('ffmpeg tidak terpasang');
    final finished = <(int, int, String?)>[];
    final controller = AppController(
      onBatchFinished: (done, failed, last) =>
          finished.add((done, failed, last)),
      locator: FfmpegLocator(
        settingsFile: File(p.join(temp.path, 'settings.json')),
      ),
    );
    addTearDown(controller.dispose);
    await controller.init();

    final paths = [
      for (final name in ['视频 1.mp4', 'video dua.mp4', 'tiga.mp4'])
        await makeVideo(tools, temp.path, name: name),
    ];
    final bad = File(p.join(temp.path, 'rusak.mp4'))..writeAsStringSync('x');
    await controller.addFiles([bad.path, ...paths]);

    expect(controller.selected?.path, paths.first);
    expect(controller.framePath, isNotNull);

    await controller.start();

    expect(controller.jobs.first.status, JobStatus.failed);
    for (final job in controller.jobs.skip(1)) {
      expect(job.status, JobStatus.done, reason: job.error);
      expect(File(job.outputPath!).existsSync(), isTrue);
    }
    expect(controller.busy, isFalse);
    expect(finished, [(3, 0, controller.jobs.last.outputPath)]);
    expect(controller.canStart, isFalse);
  });
}
