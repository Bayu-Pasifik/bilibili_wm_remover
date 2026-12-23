import 'package:bilibili_wm_remover/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('menampilkan judul aplikasi', (tester) async {
    await tester.pumpWidget(const WmRemoverApp());
    expect(find.text('Bilibili WM Remover'), findsOneWidget);
  });
}
