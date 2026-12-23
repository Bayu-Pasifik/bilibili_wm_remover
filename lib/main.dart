import 'package:material_ui/material_ui.dart';

import 'ui/home_page.dart';

void main() => runApp(const WmRemoverApp());

class WmRemoverApp extends StatelessWidget {
  const WmRemoverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bilibili WM Remover',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF00A1D6)),
      home: const HomePage(),
    );
  }
}
