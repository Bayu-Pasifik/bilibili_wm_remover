import 'dart:convert';
import 'dart:io';

import 'package:bilibili_wm_remover/main.dart';
import 'package:bilibili_wm_remover/models/video_info.dart';
import 'package:bilibili_wm_remover/models/video_job.dart';
import 'package:bilibili_wm_remover/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

void main() {
  testWidgets('garis pembanding bisa digeser dan kotak bisa diperbesar', (
    tester,
  ) async {
    final temp = Directory.systemTemp.createTempSync('wm_cmp');
    addTearDown(() => temp.deleteSync(recursive: true));
    final png = File(p.join(temp.path, 'a.png'))
      ..writeAsBytesSync(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
        ),
      );
    final job = VideoJob('a.mp4')
      ..status = JobStatus.ready
      ..info = const VideoInfo(
        width: 1920,
        height: 1080,
        duration: Duration(minutes: 1),
        hasAudio: false,
      );
    final controller = AppController()
      ..jobs.add(job)
      ..selected = job
      ..showResult = true
      ..framePath = png.path
      ..resultPath = png.path;
    await tester.pumpWidget(WmRemoverApp(controller: controller));

    final line = find.byKey(const ValueKey('compare-line'));
    final area = tester.getRect(find.byKey(const ValueKey('compare-area')));
    expect(tester.getCenter(line).dx, closeTo(area.center.dx, 1));
    await tester.tapAt(Offset(area.left + area.width * 0.25, area.center.dy));
    await tester.pump();
    expect(
      tester.getCenter(line).dx,
      closeTo(area.left + area.width * 0.25, 1),
    );

    await tester.tap(find.byTooltip('Perbesar kotak aktif'));
    await tester.pump();
    expect(find.byTooltip('Tampilkan seluruh frame'), findsOneWidget);
    expect(find.byType(Transform), findsWidgets);
  });
}
