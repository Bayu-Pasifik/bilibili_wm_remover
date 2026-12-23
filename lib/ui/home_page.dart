import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/video_files.dart';
import '../services/desktop_actions.dart';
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
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    controller =
        widget.controller ??
        (AppController(onBatchFinished: _notifyFinished)..init());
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

  void _notifyFinished(int done, int failed, String? lastOutput) {
    showNotification(
      'Pemrosesan selesai',
      batchSummary(done, failed),
      onClick: lastOutput == null
          ? null
          : () => controller.revealFile(lastOutput),
    );
  }

  Future<void> _addFiles() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: videoExtensions,
    );
    await controller.addFiles([for (final file in files) ?file.path]);
  }

  void _showMessage(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _dropFiles(List<String> paths) async {
    final videos = videoPaths(paths);
    if (!controller.hasFfmpeg) {
      _showMessage('ffmpeg belum ditemukan.');
    } else if (videos.isEmpty) {
      _showMessage('Tidak ada file video yang didukung.');
    } else {
      await controller.addFiles(videos);
    }
  }

  Future<void> _chooseFfmpeg() async {
    final picked = await FilePicker.pickDirectory(
      dialogTitle: 'Folder berisi ffmpeg.exe dan ffprobe.exe',
    );
    if (picked == null) return;
    final dir = picked.toFilePath();
    final ok = await controller.useFfmpegDirectory(dir);
    if (!ok && mounted) {
      _showMessage('ffmpeg/ffprobe tidak ditemukan di folder itu.');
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
      body: DropTarget(
        // Nonaktif saat dialog terbuka di atas halaman ini.
        enable: ModalRoute.isCurrentOf(context) ?? true,
        onDragEntered: (_) => setState(() => _dragging = true),
        onDragExited: (_) => setState(() => _dragging = false),
        onDragDone: (details) =>
            _dropFiles([for (final file in details.files) file.path]),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: _dragging
                ? Border.all(
                    color: Theme.of(context).colorScheme.primary,
                    width: 3,
                  )
                : null,
          ),
          child: _body(),
        ),
      ),
    );
  }

  Widget _body() => ListenableBuilder(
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
  );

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
