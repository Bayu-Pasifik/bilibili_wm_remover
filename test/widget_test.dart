import 'package:bilibili_wm_remover/main.dart';
import 'package:bilibili_wm_remover/models/video_info.dart';
import 'package:bilibili_wm_remover/models/video_job.dart';
import 'package:bilibili_wm_remover/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

VideoJob readyJob(String path) => VideoJob(path)
  ..status = JobStatus.ready
  ..info = const VideoInfo(
    width: 1920,
    height: 1080,
    duration: Duration(minutes: 4),
    hasAudio: true,
  );

void main() {
  testWidgets('layar awal tanpa ffmpeg menampilkan banner', (tester) async {
    await tester.pumpWidget(WmRemoverApp(controller: AppController()));
    expect(find.text('Belum ada video'), findsOneWidget);
    expect(find.text('Pilih folder ffmpeg'), findsOneWidget);
  });

  testWidgets('daftar antrean menampilkan status', (tester) async {
    final controller = AppController()
      ..jobs.addAll([
        readyJob('a.mp4'),
        readyJob('b.mp4')
          ..status = JobStatus.processing
          ..progress = 0.45,
        VideoJob('c.mp4')
          ..status = JobStatus.failed
          ..error = 'rusak',
      ]);
    await tester.pumpWidget(WmRemoverApp(controller: controller));
    expect(find.text('1920x1080'), findsOneWidget);
    expect(find.text('Memproses 45%'), findsOneWidget);
    expect(find.text('rusak'), findsOneWidget);
  });
}
