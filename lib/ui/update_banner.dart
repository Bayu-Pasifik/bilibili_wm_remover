import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';
import '../state/update_controller.dart';

class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, required this.updater, required this.app});

  final UpdateController updater;
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([updater, app]),
      builder: (context, _) {
        final release = updater.release;
        if (release == null || updater.dismissed) {
          return const SizedBox.shrink();
        }
        final downloading = updater.status == UpdateStatus.downloading;
        final detail =
            updater.message ??
            (app.busy
                ? 'Bisa dipasang setelah pemrosesan selesai.'
                : release.notes);
        return MaterialBanner(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Versi ${release.version} tersedia.'),
              if (detail.isNotEmpty)
                Text(detail, maxLines: 3, overflow: TextOverflow.ellipsis),
              if (downloading) LinearProgressIndicator(value: updater.progress),
            ],
          ),
          actions: [
            TextButton(
              onPressed: downloading ? null : updater.dismiss,
              child: const Text('Nanti'),
            ),
            FilledButton(
              onPressed: downloading || app.busy
                  ? null
                  : () => updater.install(isBusy: () => app.busy),
              child: const Text('Perbarui'),
            ),
          ],
        );
      },
    );
  }
}
