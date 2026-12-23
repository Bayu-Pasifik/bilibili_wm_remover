import 'dart:convert';

import 'package:bilibili_wm_remover/models/video_info.dart';
import 'package:bilibili_wm_remover/models/wm_region.dart';
import 'package:bilibili_wm_remover/services/ffmpeg_args.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const info = VideoInfo(
  width: 1920,
  height: 1080,
  duration: Duration(seconds: 10),
  hasAudio: true,
);

void main() {
  test('beberapa kotak dirangkai dengan koma', () {
    final filter = delogoFilter(
      const [WmRegion(0.5, 0.1, 0.25, 0.2), WmRegion(0.1, 0.1, 0.1, 0.1)],
      1000,
      500,
    );
    expect(
      filter,
      'delogo=x=500:y=50:w=250:h=100,delogo=x=100:y=50:w=100:h=50',
    );
  });

  test('audio disalin, atau aac sebagai cadangan', () {
    List<String> args(bool copy) => processArgs(
      input: 'a.mp4',
      output: 'b.mp4',
      filter: 'f',
      info: info,
      copyAudio: copy,
    );
    expect(args(true), containsAllInOrder(['-c:a', 'copy']));
    expect(args(false), containsAllInOrder(['-c:a', 'aac']));
    expect(args(true).last, 'b.mp4');
  });

  test('probe: rotasi, cover art, audio', () {
    final result = parseProbe(
      jsonEncode({
        'streams': [
          {
            'codec_type': 'video',
            'width': 50,
            'height': 50,
            'disposition': {'attached_pic': 1},
          },
          {
            'codec_type': 'video',
            'width': 1920,
            'height': 1080,
            'side_data_list': [
              {'rotation': -90},
            ],
          },
        ],
        'format': {'duration': '12.5'},
      }),
    );
    expect((result.width, result.height), (1080, 1920));
    expect(result.duration, const Duration(milliseconds: 12500));
    expect(result.hasAudio, isFalse);
  });

  test('probe tanpa video ditolak', () {
    expect(() => parseProbe('{"streams":[]}'), throwsFormatException);
  });

  test('progress', () {
    expect(parseProgress('out_time_us=5000000', info.duration), 0.5);
    expect(parseProgress('out_time_us=N/A', info.duration), isNull);
    expect(parseProgress('frame=1', info.duration), isNull);
  });

  test('nama output tidak menimpa file lama', () {
    final input = p.join('dir', '视频 1.flv');
    final first = p.join('dir', '视频 1_nowm.mp4');
    expect(outputPathFor(input, exists: (_) => false), first);
    expect(
      outputPathFor(input, exists: (path) => path == first),
      p.join('dir', '视频 1_nowm (2).mp4'),
    );
  });
}
