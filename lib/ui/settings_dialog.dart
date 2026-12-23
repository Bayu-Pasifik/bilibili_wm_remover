import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/video_encoder.dart';
import '../state/app_controller.dart';
import '../state/update_controller.dart';

class SettingsDialog extends StatelessWidget {
  const SettingsDialog({
    super.key,
    required this.controller,
    required this.onChooseFfmpeg,
    this.updater,
  });

  final AppController controller;
  final Future<void> Function() onChooseFfmpeg;
  final UpdateController? updater;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pengaturan'),
      content: SizedBox(
        width: 420,
        child: ListenableBuilder(
          listenable: Listenable.merge([controller, updater]),
          builder: (context, _) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: const Text('Folder hasil'),
                  subtitle: Text(
                    controller.outputDir ?? 'Sama dengan folder video asli',
                  ),
                  trailing: controller.outputDir == null
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.restart_alt),
                          tooltip: 'Kembalikan ke folder asli',
                          onPressed: () => controller.setOutputDir(null),
                        ),
                  onTap: () async {
                    final dir = await FilePicker.pickDirectory();
                    if (dir != null) controller.setOutputDir(dir.toFilePath());
                  },
                ),
                ListTile(
                  title: const Text('Kualitas'),
                  subtitle: DropdownButton<int>(
                    isExpanded: true,
                    value: controller.crf,
                    items: [
                      for (final entry in AppController.qualities.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (value) => controller.setCrf(value!),
                  ),
                ),
                ListTile(
                  title: const Text('Encoder'),
                  subtitle: DropdownButton<VideoEncoder>(
                    isExpanded: true,
                    value: controller.encoder,
                    items: [
                      for (final encoder in controller.encoders)
                        DropdownMenuItem(
                          value: encoder,
                          child: Text(encoder.label),
                        ),
                    ],
                    onChanged: controller.busy
                        ? null
                        : (value) => controller.setEncoder(value!),
                  ),
                ),
                ListTile(
                  title: const Text('Lokasi ffmpeg'),
                  subtitle: Text(
                    controller.ffmpegDirectory ?? 'Belum ditemukan',
                  ),
                  onTap: controller.busy ? null : onChooseFfmpeg,
                ),
                if (updater case final updater?) _versionTile(updater),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    );
  }

  Widget _versionTile(UpdateController updater) => ListTile(
    title: Text('Versi ${updater.currentVersion ?? '-'}'),
    subtitle: Text(switch (updater.status) {
      UpdateStatus.idle => 'Klik untuk cek update',
      UpdateStatus.checking => 'Memeriksa...',
      UpdateStatus.upToDate => 'Sudah versi terbaru',
      UpdateStatus.available => 'Versi ${updater.release!.version} tersedia',
      UpdateStatus.downloading => 'Mengunduh update...',
      UpdateStatus.failed => updater.message!,
    }),
    onTap: updater.working ? null : updater.check,
  );
}
