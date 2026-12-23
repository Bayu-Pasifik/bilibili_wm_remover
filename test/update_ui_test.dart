import 'package:bilibili_wm_remover/main.dart';
import 'package:bilibili_wm_remover/services/release_info.dart';
import 'package:bilibili_wm_remover/services/update_service.dart';
import 'package:bilibili_wm_remover/state/app_controller.dart';
import 'package:bilibili_wm_remover/state/update_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeService extends UpdateService {
  FakeService(this.version);
  final String version;

  @override
  Future<ReleaseInfo?> fetchLatest() async => ReleaseInfo(
    version: version,
    notes: 'Perbaikan',
    zipUrl: Uri.parse('https://example.com/z'),
    checksumUrl: Uri.parse('https://example.com/s'),
    pageUrl: Uri.parse('https://example.com/r'),
  );
}

UpdateController updaterFor(String latest) => UpdateController(
  service: FakeService(latest),
  currentVersion: () async => '1.0.0',
  quit: () {},
);

void main() {
  testWidgets('banner muncul, nonaktif saat memproses, bisa ditutup', (
    tester,
  ) async {
    final app = AppController();
    final updater = updaterFor('1.0.1');
    await updater.check();
    await tester.pumpWidget(WmRemoverApp(controller: app, updater: updater));
    expect(find.text('Versi 1.0.1 tersedia.'), findsOneWidget);

    FilledButton button() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Perbarui'),
    );
    expect(button().onPressed, isNotNull);
    app
      ..busy = true
      ..setCrf(18);
    await tester.pump();
    expect(button().onPressed, isNull);

    await tester.tap(find.text('Nanti'));
    await tester.pump();
    expect(find.text('Versi 1.0.1 tersedia.'), findsNothing);
  });

  testWidgets('versi sama: tanpa banner, status di pengaturan', (tester) async {
    final updater = updaterFor('1.0.0');
    await updater.check();
    await tester.pumpWidget(
      WmRemoverApp(controller: AppController(), updater: updater),
    );
    expect(find.text('Perbarui'), findsNothing);
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Versi 1.0.0'), findsOneWidget);
    expect(find.text('Sudah versi terbaru'), findsOneWidget);
  });
}
