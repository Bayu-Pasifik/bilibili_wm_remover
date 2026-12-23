import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';
import '../state/update_controller.dart';
import 'controls.dart';
import 'job_list.dart';
import 'preview_canvas.dart';
import 'settings_dialog.dart';
import 'update_banner.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.controller, this.updater});

  /// Untuk pengujian; jika null dibuat dan diinisialisasi di sini.
  final AppController? controller;
  final UpdateController? updater;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final AppController controller;
  UpdateController? updater;

  @override
  void initState() {
    super.initState();
    controller = widget.controller ?? (AppController()..init());
    // Cek otomatis hanya pada aplikasi sungguhan, bukan saat pengujian.
    updater =
        widget.updater ??
        (widget.controller == null ? (UpdateController()..check()) : null);
  }

  @override
  void dispose() {
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  Future<void> _addFiles() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['mp4', 'mkv', 'flv', 'mov', 'webm'],
    );
    await controller.addFiles([for (final file in files) ?file.path]);
  }

  Future<void> _chooseFfmpeg() async {
    final picked = await FilePicker.pickDirectory(
      dialogTitle: 'Folder berisi ffmpeg.exe dan ffprobe.exe',
    );
    if (picked == null) return;
    final dir = picked.toFilePath();
    final ok = await controller.useFfmpegDirectory(dir);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ffmpeg/ffprobe tidak ditemukan di folder itu.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bilibili WM Remover'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Pengaturan',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => SettingsDialog(
                controller: controller,
                onChooseFfmpeg: _chooseFfmpeg,
                updater: updater,
              ),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => Column(
          children: [
            if (updater case final updater?)
              UpdateBanner(updater: updater, app: controller),
            if (!controller.hasFfmpeg && !controller.initializing)
              MaterialBanner(
                content: const Text('ffmpeg belum ditemukan.'),
                actions: [
                  TextButton(
                    onPressed: _chooseFfmpeg,
                    child: const Text('Pilih folder ffmpeg'),
                  ),
                ],
              ),
            Expanded(
              child: Row(
                children: [
                  SizedBox(width: 280, child: _sidebar()),
                  const VerticalDivider(width: 1),
                  Expanded(child: _workspace()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sidebar() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton.icon(
          onPressed: controller.hasFfmpeg ? _addFiles : null,
          icon: const Icon(Icons.add),
          label: const Text('Tambah video'),
        ),
      ),
      Expanded(child: JobList(controller: controller)),
    ],
  );

  Widget _workspace() => Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      children: [
        Expanded(child: PreviewCanvas(controller: controller)),
        const SizedBox(height: 8),
        Controls(controller: controller),
      ],
    ),
  );
}
