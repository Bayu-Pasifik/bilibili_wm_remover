import 'dart:io';

import 'package:bilibili_wm_remover/models/video_encoder.dart';
import 'package:bilibili_wm_remover/models/wm_region.dart';
import 'package:bilibili_wm_remover/services/ffmpeg_args.dart';
import 'package:bilibili_wm_remover/services/ffmpeg_locator.dart';
import 'package:bilibili_wm_remover/services/ffmpeg_service.dart';
import 'package:bilibili_wm_remover/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'helpers.dart';

void main() {
  test('argumen tiap encoder', () {
    expect(VideoEncoder.cpu.args(18), contains('-crf'));
    for (final encoder in VideoEncoder.values) {
      expect(encoder.args(23), containsAllInOrder(['-c:v', encoder.codec]));
      expect(encoder.args(23), contains('23'));
    }
    expect(encoderTestArgs(VideoEncoder.nvenc), contains('h264_nvenc'));
  });

  test('pilihan encoder diingat, yang tidak tersedia jatuh ke CPU', () async {
    final temp = Directory.systemTemp.createTempSync('wm_enc');
    addTearDown(() => temp.deleteSync(recursive: true));
    Future<AppController> open() async {
      final controller = AppController(
        locator: FfmpegLocator(
          settingsFile: File(p.join(temp.path, 'settings.json')),
          environment: const {},
        ),
      );
      await controller.init();
      return controller;
    }

    (await open()).setEncoder(VideoEncoder.amf);
    final second = await open();
    expect(second.preferredEncoder, VideoEncoder.amf);
    expect(second.encoder, VideoEncoder.cpu);
  });

  test('setiap encoder yang terdeteksi menghasilkan video', () async {
    final tools = await findTools();
    if (tools == null) return markTestSkipped('ffmpeg tidak terpasang');
    final temp = Directory.systemTemp.createTempSync('wm enc ');
    addTearDown(() => temp.deleteSync(recursive: true));
    final service = FfmpegService(tools);
    final input = await makeVideo(tools, temp.path);
    final info = await service.probe(input);
    final encoders = await service.availableEncoders();
    printOnFailure('encoder: $encoders');
    // ignore: avoid_print
    print('encoder tersedia: ${[for (final e in encoders) e.name]}');
    for (final encoder in encoders) {
      final output = p.join(temp.path, '${encoder.name}.mp4');
      final used = await service.process(
        input: input,
        output: output,
        regions: [WmRegion.topRight],
        info: info,
        encoder: encoder,
      );
      expect(used, encoder);
      expect((await service.probe(output)).width, 320);
    }
  });

  test('GPU gagal diulang dengan CPU', () async {
    final tools = await findTools();
    if (tools == null) return markTestSkipped('ffmpeg tidak terpasang');
    final temp = Directory.systemTemp.createTempSync('wm fall ');
    addTearDown(() => temp.deleteSync(recursive: true));
    final service = FfmpegService(tools);
    final available = await service.availableEncoders();
    final broken = VideoEncoder.values
        .where((e) => !available.contains(e))
        .firstOrNull;
    if (broken == null) return markTestSkipped('semua encoder tersedia');
    final input = await makeVideo(tools, temp.path);
    final output = p.join(temp.path, 'out.mp4');
    final used = await service.process(
      input: input,
      output: output,
      regions: [WmRegion.topRight],
      info: await service.probe(input),
      encoder: broken,
    );
    expect(used, VideoEncoder.cpu);
    expect(File(output).existsSync(), isTrue);
  });
}
