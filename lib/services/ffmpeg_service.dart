import 'dart:convert';
import 'dart:io';

import '../models/video_info.dart';
import 'ffmpeg_args.dart';
import 'ffmpeg_locator.dart';

class FfmpegException implements Exception {
  const FfmpegException(this.message);
  final String message;

  @override
  String toString() => message;
}

class FfmpegService {
  const FfmpegService(this.tools);

  final FfmpegTools tools;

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
}

String _lastLines(String text, [int count = 3]) {
  final lines = const LineSplitter()
      .convert(text)
      .where((line) => line.trim().isNotEmpty)
      .toList();
  return lines
      .skip(lines.length > count ? lines.length - count : 0)
      .join('\n');
}
