import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../models/video_job.dart';
import '../state/app_controller.dart';

class JobList extends StatelessWidget {
  const JobList({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.jobs.isEmpty) {
      return const Center(child: Text('Belum ada video'));
    }
    return ListView(
      children: [for (final job in controller.jobs) _tile(context, job)],
    );
  }

  Widget _tile(BuildContext context, VideoJob job) {
    final info = job.info;
    final status = switch (job.status) {
      JobStatus.loading => 'Membaca...',
      JobStatus.ready =>
        '${info!.width}x${info.height}'
            '${job.ownRegions == null ? '' : ' · kotak khusus'}',
      JobStatus.processing => 'Memproses ${(job.progress * 100).round()}%',
      JobStatus.done =>
        'Selesai: ${p.basename(job.outputPath!)}'
            '${job.usedCpuFallback ? ' (GPU gagal, pakai CPU)' : ''}',
      JobStatus.failed => job.error ?? 'Gagal',
      JobStatus.cancelled => 'Dibatalkan',
    };
    return ListTile(
      selected: controller.selected == job,
      onTap: info == null ? null : () => controller.select(job),
      title: Text(
        p.basename(job.path),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            status,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: job.status == JobStatus.failed
                ? TextStyle(color: Theme.of(context).colorScheme.error)
                : null,
          ),
          if (job.status == JobStatus.processing)
            LinearProgressIndicator(value: job.progress),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (job.status == JobStatus.done)
            IconButton(
              icon: const Icon(Icons.folder_open),
              tooltip: 'Buka folder',
              onPressed: () => controller.revealFile(job.outputPath!),
            ),
          if (!controller.busy)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Hapus dari daftar',
              onPressed: () => controller.remove(job),
            ),
        ],
      ),
    );
  }
}
