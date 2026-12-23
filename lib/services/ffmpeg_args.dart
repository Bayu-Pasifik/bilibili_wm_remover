import 'dart:convert';

import 'package:path/path.dart' as p;

import '../models/video_encoder.dart';
import '../models/video_info.dart';
import '../models/wm_region.dart';

String delogoFilter(List<WmRegion> regions, int width, int height) => regions
    .map((region) {
      final r = region.toPixels(width, height);
      final box = 'delogo=x=${r.x}:y=${r.y}:w=${r.w}:h=${r.h}';
      return region.isTimed ? "$box:enable='${_enable(region)}'" : box;
    })
    .join(',');

/// Filter untuk satu frame pratinjau. Seek membuat waktu filter mulai dari 0,
/// jadi kotak dipilih di sini, bukan lewat `enable`.
String? previewFilter(
  List<WmRegion> regions,
  int width,
  int height,
  Duration time,
) {
  final active = [
    for (final r in regions)
      if (r.isActiveAt(time)) r.withRange(null, null),
  ];
  return active.isEmpty ? null : delogoFilter(active, width, height);
}

String _enable(WmRegion region) {
  String seconds(Duration d) => (d.inMilliseconds / 1000).toStringAsFixed(3);
  return switch ((region.start, region.end)) {
    (final start?, final end?) =>
      'between(t,${seconds(start)},${seconds(end)})',
    (final start?, null) => 'gte(t,${seconds(start)})',
    (null, final end?) => 'lte(t,${seconds(end)})',
    _ => '1',
  };
}

List<String> probeArgs(String input) => [
  '-v',
  'error',
  '-print_format',
  'json',
  '-show_streams',
  '-show_format',
  input,
];

List<String> frameArgs({
  required String input,
  required Duration time,
  required String output,
  String? filter,
}) => [
  '-hide_banner',
  '-loglevel',
  'error',
  '-nostdin',
  '-y',
  '-ss',
  (time.inMilliseconds / 1000).toStringAsFixed(3),
  '-i',
  input,
  '-map',
  '0:V:0',
  '-frames:v',
  '1',
  if (filter != null) ...['-vf', filter],
  output,
];

/// Encode sangat singkat untuk memastikan GPU benar-benar bisa dipakai.
List<String> encoderTestArgs(VideoEncoder encoder) => [
  '-hide_banner',
  '-loglevel',
  'error',
  '-nostdin',
  '-f',
  'lavfi',
  '-i',
  'color=s=320x240:d=0.2',
  ...encoder.args(23),
  '-f',
  'null',
  '-',
];

List<String> processArgs({
  required String input,
  required String output,
  required String filter,
  required VideoInfo info,
  int crf = 18,
  bool copyAudio = true,
  VideoEncoder encoder = VideoEncoder.cpu,
}) {
  // yuv420p butuh dimensi genap.
  final even = info.width.isEven && info.height.isEven;
  return [
    '-hide_banner',
    '-loglevel',
    'error',
    '-nostdin',
    '-y',
    '-i',
    input,
    '-map',
    '0:V:0',
    '-map',
    '0:a?',
    '-vf',
    filter,
    ...encoder.args(crf),
    '-pix_fmt',
    switch (encoder) {
      VideoEncoder.cpu => even ? 'yuv420p' : 'yuv444p',
      VideoEncoder.qsv => 'nv12',
      _ => 'yuv420p',
    },
    if (copyAudio) ...['-c:a', 'copy'] else ...['-c:a', 'aac', '-b:a', '192k'],
    '-movflags',
    '+faststart',
    '-progress',
    'pipe:1',
    '-nostats',
    output,
  ];
}

VideoInfo parseProbe(String json) {
  final data = jsonDecode(json) as Map<String, dynamic>;
  final streams = (data['streams'] as List? ?? const [])
      .cast<Map<String, dynamic>>();
  final video = streams.where(
    (s) =>
        s['codec_type'] == 'video' &&
        (s['disposition'] as Map?)?['attached_pic'] != 1,
  );
  if (video.isEmpty) {
    throw const FormatException('File tidak memiliki stream video.');
  }
  final v = video.first;
  var width = v['width'] as int;
  var height = v['height'] as int;
  var rotation = 0;
  for (final side in (v['side_data_list'] as List? ?? const [])) {
    final value = (side as Map)['rotation'];
    if (value is num) rotation = value.toInt();
  }
  // ffmpeg memutar otomatis sebelum filter dijalankan.
  if (rotation.abs() % 180 == 90) (width, height) = (height, width);

  final seconds =
      double.tryParse(
        '${(data['format'] as Map?)?['duration'] ?? v['duration']}',
      ) ??
      0;
  return VideoInfo(
    width: width,
    height: height,
    duration: Duration(microseconds: (seconds * 1e6).round()),
    hasAudio: streams.any((s) => s['codec_type'] == 'audio'),
  );
}

/// Mengembalikan progress 0..1 dari satu baris keluaran `-progress`.
double? parseProgress(String line, Duration total) {
  const key = 'out_time_us=';
  if (!line.startsWith(key) || total.inMicroseconds <= 0) return null;
  final us = int.tryParse(line.substring(key.length).trim());
  if (us == null) return null;
  return (us / total.inMicroseconds).clamp(0.0, 1.0);
}

/// `<nama>_nowm.mp4`, diberi nomor jika sudah ada.
String outputPathFor(
  String input, {
  String? outputDir,
  required bool Function(String path) exists,
}) {
  final dir = outputDir ?? p.dirname(input);
  final name = '${p.basenameWithoutExtension(input)}_nowm';
  var candidate = p.join(dir, '$name.mp4');
  for (var i = 2; exists(candidate); i++) {
    candidate = p.join(dir, '$name ($i).mp4');
  }
  return candidate;
}
