import 'package:bilibili_wm_remover/main.dart';
import 'package:bilibili_wm_remover/models/video_info.dart';
import 'package:bilibili_wm_remover/models/video_job.dart';
import 'package:bilibili_wm_remover/models/wm_region.dart';
import 'package:bilibili_wm_remover/state/app_controller.dart';
import 'package:flutter/gestures.dart';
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

  testWidgets('kotak bisa digeser dan diubah ukurannya', (tester) async {
    final controller = AppController()..jobs.add(readyJob('a.mp4'));
    controller.selected = controller.jobs.first;
    await tester.pumpWidget(WmRemoverApp(controller: controller));

    final before = controller.regions.first;
    await tester.drag(
      find.byKey(const ValueKey('region-0')),
      const Offset(-60, 30),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    final moved = controller.regions.first;
    expect(moved.x, lessThan(before.x));
    expect(moved.y, greaterThan(before.y));

    await tester.drag(
      find.byKey(const ValueKey('handle-0')),
      const Offset(20, 20),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(controller.regions.first.w, greaterThan(moved.w));
    expect(controller.regions.first.h, greaterThan(moved.h));
  });

  testWidgets('preset, tambah kotak, dan tombol proses', (tester) async {
    final controller = AppController()..jobs.add(readyJob('a.mp4'));
    controller.selected = controller.jobs.first;
    await tester.pumpWidget(WmRemoverApp(controller: controller));

    await tester.tap(find.text('Kiri atas'));
    expect(controller.regions.single, WmRegion.topLeft);

    await tester.tap(find.text('Kotak'));
    await tester.pump();
    expect(controller.regions, hasLength(2));
    await tester.tap(find.text('Hapus kotak'));
    await tester.pump();
    expect(controller.regions, hasLength(1));

    expect(find.text('00:00 / 04:00'), findsOneWidget);
    // Tanpa ffmpeg tombol proses nonaktif.
    final button = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Proses'),
        matching: find.bySubtype<FilledButton>(),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('simpan, pakai, dan hapus preset sendiri', (tester) async {
    final controller = AppController()..jobs.add(readyJob('a.mp4'));
    controller.selected = controller.jobs.first;
    await tester.pumpWidget(WmRemoverApp(controller: controller));
    controller.applyPreset(WmRegion.topLeft);
    await tester.pump();

    await tester.tap(find.text('Preset saya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan kotak sekarang...'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'uploader X');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(controller.presets.single.name, 'uploader X');

    controller.applyPreset(WmRegion.topRight);
    await tester.tap(find.text('Preset saya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('uploader X'));
    await tester.pumpAndSettle();
    expect(controller.regions.single, WmRegion.topLeft);

    await tester.tap(find.text('Preset saya'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus preset uploader X'));
    await tester.pumpAndSettle();
    expect(controller.presets, isEmpty);
  });

  testWidgets('video selesai punya tombol buka folder', (tester) async {
    final opened = <String>[];
    final controller =
        AppController(revealFile: (path) async => opened.add(path))
          ..jobs.addAll([
            readyJob('a.mp4')
              ..status = JobStatus.done
              ..outputPath = 'a_nowm.mp4',
            readyJob('b.mp4'),
          ]);
    await tester.pumpWidget(WmRemoverApp(controller: controller));
    await tester.tap(find.byTooltip('Buka folder'));
    expect(opened, ['a_nowm.mp4']);
  });

  testWidgets('menu waktu mengatur rentang kotak aktif', (tester) async {
    final controller = AppController()..jobs.add(readyJob('a.mp4'));
    controller.selected = controller.jobs.first;
    controller.previewTime = const Duration(seconds: 5);
    await tester.pumpWidget(WmRemoverApp(controller: controller));

    await tester.tap(find.byTooltip('Waktu kotak aktif'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai di sini'));
    await tester.pumpAndSettle();
    expect(controller.regions.single.start, const Duration(seconds: 5));
    expect(find.text(' 00:05 - akhir'), findsOneWidget);
  });

  testWidgets('pengaturan mengubah kualitas', (tester) async {
    final controller = AppController();
    await tester.pumpWidget(WmRemoverApp(controller: controller));
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Sama dengan folder video asli'), findsOneWidget);

    await tester.tap(find.text('Seimbang (CRF 18)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hemat (CRF 23, file kecil)').last);
    await tester.pumpAndSettle();
    expect(controller.crf, 23);
  });
}
