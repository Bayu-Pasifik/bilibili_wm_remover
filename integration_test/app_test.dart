import 'dart:io';
import 'dart:ui' as ui;

import 'package:bilibili_wm_remover/main.dart';
import 'package:bilibili_wm_remover/models/video_job.dart';
import 'package:bilibili_wm_remover/services/ffmpeg_locator.dart';
import 'package:bilibili_wm_remover/state/app_controller.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../test/helpers.dart';

/// Menjalankan aplikasi asli di Windows.
/// Screenshot disimpan jika `--dart-define=SHOTS=<folder>` diberikan.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const shots = String.fromEnvironment('SHOTS');
  final boundary = GlobalKey();

  Future<void> shot(WidgetTester tester, String name) async {
    if (shots.isEmpty) return;
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(p.join(shots, '$name.png'))
        .writeAsBytesSync(data!.buffer.asUint8List());
  }

  Future<void> waitFor(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 600 && !done(); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(done(), isTrue);
  }

  testWidgets('tambah video, pratinjau, dan proses', (tester) async {
    final tools = await findTools();
    if (tools == null) return markTestSkipped('ffmpeg tidak terpasang');
    final temp = Directory.systemTemp.createTempSync('wm app 中文 ');
    // Jangan menyentuh pengaturan asli pengguna.
    final controller = AppController(
      locator: FfmpegLocator(
        settingsFile: File(p.join(temp.path, 'settings.json')),
      ),
    );
    await controller.init();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: WmRemoverApp(controller: controller),
      ),
    );

    final video = await makeVideo(tools, temp.path, name: '视频 uji.mp4');
    // Meniru pesan yang dikirim plugin native saat file dijatuhkan.
    Future<void> native(String method, Object? args) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'desktop_drop',
        const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
        (_) {},
      );
      await tester.pump();
    }

    final ratio = tester.view.devicePixelRatio;
    await native('entered', [200.0 * ratio, 200.0 * ratio]);
    await native('performOperation', [video, p.join(temp.path, 'x.txt')]);
    await waitFor(tester, () => controller.framePath != null);
    await shot(tester, '1-kotak');

    await tester.tap(find.text('Pratinjau hasil'));
    await waitFor(tester, () => !controller.loadingFrame);
    expect(controller.resultPath, isNotNull);
    await shot(tester, '2-pratinjau');

    await tester.tap(find.byTooltip('Perbesar kotak aktif'));
    await tester.pump();
    await shot(tester, '2b-perbesar');
    await tester.tap(find.byTooltip('Tampilkan seluruh frame'));
    await tester.pump();

    await tester.tap(find.text('Proses'));
    await waitFor(
      tester,
      () => !controller.busy && controller.jobs.single.status == JobStatus.done,
    );
    expect(File(controller.jobs.single.outputPath!).existsSync(), isTrue);
    await shot(tester, '3-selesai');

    controller.dispose();
    temp.deleteSync(recursive: true);
  });
}
