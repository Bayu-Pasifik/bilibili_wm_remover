import 'dart:io';

import 'package:bilibili_wm_remover/services/ffmpeg_locator.dart';
import 'package:path/path.dart' as p;

Future<FfmpegTools?> findTools() => FfmpegLocator(
  settingsFile: File(p.join(Directory.systemTemp.path, 'wm_none.json')),
).locate();

/// Video sintetis 320x240 dengan kotak putih di kanan atas sebagai "watermark".
Future<String> makeVideo(
  FfmpegTools tools,
  String dir, {
  String name = 'contoh.mp4',
  int seconds = 2,
  String audioCodec = 'aac',
}) async {
  final path = p.join(dir, name);
  final result = await Process.run(tools.ffmpeg, [
    '-loglevel',
    'error',
    '-y',
    '-f',
    'lavfi',
    '-i',
    'color=c=0x204060:s=320x240:r=25:d=$seconds',
    '-f',
    'lavfi',
    '-i',
    'sine=frequency=440:duration=$seconds',
    '-vf',
    'drawbox=x=260:y=10:w=48:h=16:color=white:t=fill',
    '-c:v',
    'libx264',
    '-pix_fmt',
    'yuv420p',
    '-c:a',
    audioCodec,
    path,
  ]);
  if (result.exitCode != 0) throw StateError('${result.stderr}');
  return path;
}
