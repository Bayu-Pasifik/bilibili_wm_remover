import 'dart:convert';
import 'dart:io';

import '../models/video_encoder.dart';
import '../models/video_info.dart';
import '../models/wm_region.dart';
import 'ffmpeg_args.dart';
import 'ffmpeg_locator.dart';

class FfmpegException implements Exception {
  const FfmpegException(this.message);
  final String message;

  @override
  String toString() => message;
}

class FfmpegCancelled implements Exception {
  const FfmpegCancelled();
}

/// Membatalkan proses encode yang sedang berjalan.
class CancelToken {
  bool _cancelled = false;
  Process? _process;

  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
    _process?.kill();
  }
}

class FfmpegService {
  const FfmpegService(this.tools);

  final FfmpegTools tools;

  /// CPU selalu ada; encoder GPU hanya jika uji encode berhasil.
  Future<List<VideoEncoder>> availableEncoders() async {
    final found = await Future.wait([
      for (final encoder in VideoEncoder.values.skip(1))
        Process.run(tools.ffmpeg, encoderTestArgs(encoder)).then(
          (result) => result.exitCode == 0 ? encoder : null,
          onError: (_) => null,
        ),
    ]);
    return [VideoEncoder.cpu, ...found.nonNulls];
  }

  Future<VideoInfo> probe(String input) async {
    final result = await Process.run(
      tools.ffprobe,
      probeArgs(input),
      stdoutEncoding: utf8,
      stderrEncoding: const Utf8Codec(allowMalformed: true),
    );
    if (result.exitCode != 0) {
      throw FfmpegException(_lastLines('${result.stderr}'));
    }
    return parseProbe(result.stdout as String);
  }

  Future<void> extractFrame({
    required String input,
    required Duration time,
    required String output,
    String? filter,
  }) async {
    final result = await Process.run(
      tools.ffmpeg,
      frameArgs(input: input, time: time, output: output, filter: filter),
      stderrEncoding: const Utf8Codec(allowMalformed: true),
    );
    // Seek melewati akhir video selesai "sukses" tanpa menghasilkan file.
    if (result.exitCode != 0 || !File(output).existsSync()) {
      final detail = _lastLines('${result.stderr}');
      throw FfmpegException(
        detail.isEmpty ? 'Tidak ada frame pada waktu tersebut.' : detail,
      );
    }
  }

  /// Menulis ke `<output>.partial.mp4` lalu di-rename setelah sukses.
  /// Mengembalikan encoder yang dipakai: CPU jika GPU gagal.
  Future<VideoEncoder> process({
    required String input,
    required String output,
    required List<WmRegion> regions,
    required VideoInfo info,
    int crf = 18,
    VideoEncoder encoder = VideoEncoder.cpu,
    void Function(double progress)? onProgress,
    CancelToken? cancel,
  }) async {
    final token = cancel ?? CancelToken();
    final partial = File('$output.partial.mp4');
    final filter = delogoFilter(regions, info.width, info.height);

    Future<(int, String)> encode(
      VideoEncoder codec, {
      required bool copyAudio,
    }) async {
      if (token.isCancelled) throw const FfmpegCancelled();
      final process = await Process.start(
        tools.ffmpeg,
        processArgs(
          input: input,
          output: partial.path,
          filter: filter,
          info: info,
          crf: crf,
          copyAudio: copyAudio,
          encoder: codec,
        ),
      );
      token._process = process;
      if (token.isCancelled) process.kill();

      const decoder = Utf8Decoder(allowMalformed: true);
      final stdoutDone = process.stdout
          .transform(decoder)
          .transform(const LineSplitter())
          .forEach((line) {
            final value = parseProgress(line, info.duration);
            if (value != null) onProgress?.call(value);
          });
      final errors = process.stderr.transform(decoder).join();
      final code = await process.exitCode;
      await stdoutDone;
      token._process = null;
      return (code, await errors);
    }

    try {
      // H.264 di GPU tidak mendukung dimensi ganjil.
      var used = info.width.isEven && info.height.isEven
          ? encoder
          : VideoEncoder.cpu;
      Future<(int, String)> attempt() async {
        var result = await encode(used, copyAudio: true);
        // Codec audio tertentu tidak bisa masuk MP4: encode ulang ke AAC.
        if (result.$1 != 0 && info.hasAudio && !token.isCancelled) {
          result = await encode(used, copyAudio: false);
        }
        return result;
      }

      var (code, errors) = await attempt();
      if (code != 0 && used != VideoEncoder.cpu && !token.isCancelled) {
        used = VideoEncoder.cpu;
        (code, errors) = await attempt();
      }
      if (token.isCancelled) throw const FfmpegCancelled();
      if (code != 0) throw FfmpegException(_lastLines(errors));
      await partial.rename(output);
      onProgress?.call(1);
      return used;
    } finally {
      if (await partial.exists()) await partial.delete();
    }
  }
}

String _lastLines(String text, [int count = 3]) {
  final lines = const LineSplitter()
      .convert(text)
      .where((line) => line.trim().isNotEmpty)
      .toList();
  return lines.skip(lines.length > count ? lines.length - count : 0).join('\n');
}
