import 'dart:io';

import 'package:bilibili_wm_remover/models/wm_region.dart';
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

  const box = WmRegion(0.80, 0.02, 0.18, 0.12);

  test('proses menghapus kotak, ukuran dan durasi tetap', () async {
    final tools = await findTools();
    if (tools == null) return markTestSkipped('ffmpeg tidak terpasang');
    final service = FfmpegService(tools);
    final input = await makeVideo(tools, temp.path, name: '视频 dua.mp4');
    final info = await service.probe(input);
    final output = p.join(temp.path, '视频 dua_nowm.mp4');
    final progress = <double>[];

    await service.process(
      input: input,
      output: output,
      regions: const [box],
      info: info,
      onProgress: progress.add,
    );

    final result = await service.probe(output);
    expect((result.width, result.height, result.hasAudio), (320, 240, true));
    expect(
      result.duration.inMilliseconds,
      closeTo(info.duration.inMilliseconds, 100),
    );
    expect(progress.last, 1);
    expect(File('$output.partial.mp4').existsSync(), isFalse);

    // Titik tengah watermark (putih) kini sewarna latar.
    Future<int> red(String video) async {
      final run = await Process.run(tools.ffmpeg, [
        '-loglevel',
        'error',
        '-i',
        video,
        '-frames:v',
        '1',
        '-vf',
        'crop=2:2:284:18,format=rgb24',
        '-f',
        'rawvideo',
        '-',
      ], stdoutEncoding: null);
      return (run.stdout as List<int>).first;
    }

    expect(await red(input), greaterThan(200));
    expect(await red(output), lessThan(80));
  });

  test('audio yang tidak cocok untuk MP4 di-encode ulang', () async {
    final tools = await findTools();
    if (tools == null) return markTestSkipped('ffmpeg tidak terpasang');
    final service = FfmpegService(tools);
    final input = await makeVideo(
      tools,
      temp.path,
      name: 'wma.mkv',
      audioCodec: 'wmav2',
    );
    final output = p.join(temp.path, 'wma_nowm.mp4');
    await service.process(
      input: input,
      output: output,
      regions: const [box],
      info: await service.probe(input),
    );
    expect((await service.probe(output)).hasAudio, isTrue);
  });

  test('batal menghapus file partial', () async {
    final tools = await findTools();
    if (tools == null) return markTestSkipped('ffmpeg tidak terpasang');
    final service = FfmpegService(tools);
    final input = await makeVideo(tools, temp.path, seconds: 300);
    final output = p.join(temp.path, 'batal_nowm.mp4');
    final token = CancelToken();

    final run = service.process(
      input: input,
      output: output,
      regions: const [box],
      info: await service.probe(input),
      onProgress: (_) => token.cancel(),
      cancel: token,
    );

    await expectLater(run, throwsA(isA<FfmpegCancelled>()));
    expect(File(output).existsSync(), isFalse);
    expect(File('$output.partial.mp4').existsSync(), isFalse);
  });
}
