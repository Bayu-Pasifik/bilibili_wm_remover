import 'dart:io';

import 'package:bilibili_wm_remover/models/video_info.dart';
import 'package:bilibili_wm_remover/models/video_job.dart';
import 'package:bilibili_wm_remover/models/wm_region.dart';
import 'package:bilibili_wm_remover/services/ffmpeg_args.dart';
import 'package:bilibili_wm_remover/services/ffmpeg_service.dart';
import 'package:bilibili_wm_remover/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'helpers.dart';

const box = WmRegion(0.78, 0, 0.2, 0.15);
Duration s(int seconds) => Duration(seconds: seconds);

void main() {
  test('filter enable, JSON, dan pratinjau', () {
    final timed = box.withRange(s(1), s(2));
    expect(
      delogoFilter([timed], 320, 240),
      endsWith(":enable='between(t,1.000,2.000)'"),
    );
    expect(delogoFilter([box], 320, 240), isNot(contains('enable')));
    expect(previewFilter([timed], 320, 240, s(3)), isNull);
    expect(previewFilter([timed], 320, 240, s(2)), isNot(contains('enable')));
    final restored = WmRegion.fromJson(box.withRange(null, s(5)).toJson())!;
    expect((restored.start, restored.end), (null, s(5)));
    expect(restored.move(-0.1, 0).end, s(5));
  });

  test('tombol mulai dan akhiri, batas bertabrakan dilepas', () {
    final job = VideoJob('a.mp4')
      ..info = VideoInfo(
        width: 320,
        height: 240,
        duration: s(10),
        hasAudio: false,
      );
    final controller = AppController()..selected = job;
    controller.previewTime = s(4);
    controller.markStart();
    controller.previewTime = s(8);
    controller.markEnd();
    expect(controller.regions.single.start, s(4));
    expect(controller.regions.single.end, s(8));

    controller.previewTime = s(2);
    controller.markEnd();
    expect(controller.regions.single.start, isNull);
    controller.clearRange();
    expect(controller.regions.single.isTimed, isFalse);
  });

  test('watermark hanya ditambal dalam rentang waktu', () async {
    final tools = await findTools();
    if (tools == null) return markTestSkipped('ffmpeg tidak terpasang');
    final temp = Directory.systemTemp.createTempSync('wm time ');
    addTearDown(() => temp.deleteSync(recursive: true));
    final service = FfmpegService(tools);
    final input = await makeVideo(tools, temp.path, seconds: 3);
    final output = p.join(temp.path, 'out.mp4');
    await service.process(
      input: input,
      output: output,
      regions: [box.withRange(s(1), s(2))],
      info: await service.probe(input),
    );

    Future<int> redAt(String time) async {
      final result = await Process.run(tools.ffmpeg, [
        '-loglevel',
        'error',
        '-ss',
        time,
        '-i',
        output,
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

    expect(await redAt('0.4'), greaterThan(200));
    expect(await redAt('1.5'), lessThan(80));
    expect(await redAt('2.6'), greaterThan(200));
  });
}
