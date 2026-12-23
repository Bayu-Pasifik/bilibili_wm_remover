import 'dart:io';

import 'package:bilibili_wm_remover/services/ffmpeg_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'helpers.dart';

void main() {
  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('wm svc 中文 '));
  tearDown(() => temp.deleteSync(recursive: true));

  test('probe dan ambil frame', () async {
    final tools = await findTools();
    if (tools == null) return markTestSkipped('ffmpeg tidak terpasang');
    final service = FfmpegService(tools);
    final input = await makeVideo(tools, temp.path, name: '视频 satu.mp4');

    final info = await service.probe(input);
    expect((info.width, info.height, info.hasAudio), (320, 240, true));
    expect(info.duration.inSeconds, 2);

    final frame = p.join(temp.path, 'f.png');
    await service.extractFrame(
      input: input,
      time: const Duration(seconds: 1),
      output: frame,
    );
    expect(File(frame).lengthSync(), greaterThan(0));
  });

  test('file rusak ditolak', () async {
    final tools = await findTools();
    if (tools == null) return markTestSkipped('ffmpeg tidak terpasang');
    final bad = File(p.join(temp.path, 'rusak.mp4'))..writeAsStringSync('x');
    expect(
      FfmpegService(tools).probe(bad.path),
      throwsA(isA<FfmpegException>()),
    );
    // Tunggu proses selesai sebelum folder dihapus.
    await Future<void>.delayed(const Duration(seconds: 1));
  });
}
