import 'package:bilibili_wm_remover/models/video_files.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('hanya file video yang diambil, huruf besar diterima', () {
    expect(
      videoPaths([r'C:\a b\视频.MP4', r'C:\x.txt', r'C:\folder', 'y.webm']),
      [r'C:\a b\视频.MP4', 'y.webm'],
    );
  });
}
