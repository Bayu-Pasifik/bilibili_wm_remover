import 'package:material_ui/material_ui.dart';

import '../models/wm_region.dart';
import '../state/app_controller.dart';
import 'preset_menu.dart';

String formatTime(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = d.inHours > 0 ? '${d.inHours}:' : '';
  return '$hours${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

/// Slider waktu, preset kotak, pratinjau hasil, dan tombol proses.
class Controls extends StatelessWidget {
  const Controls({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final duration = controller.selected?.info?.duration;
    final busy = controller.busy;
    final editable = duration != null && !busy;
    final total = duration?.inMilliseconds.toDouble() ?? 0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Slider(
                max: total > 0 ? total : 1,
                value: controller.previewTime.inMilliseconds.toDouble().clamp(
                  0,
                  total > 0 ? total : 1,
                ),
                onChanged: duration == null
                    ? null
                    : (value) => controller.setPreviewTime(
                        Duration(milliseconds: value.round()),
                      ),
                onChangeEnd: (_) => controller.loadFrame(),
              ),
            ),
            Text(
              '${formatTime(controller.previewTime)} / '
              '${formatTime(duration ?? Duration.zero)}',
            ),
            if (duration != null) _rangeMenu(editable),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton(
              onPressed: editable
                  ? () => controller.applyPreset(WmRegion.topRight)
                  : null,
              child: const Text('Kanan atas'),
            ),
            OutlinedButton(
              onPressed: editable
                  ? () => controller.applyPreset(WmRegion.topLeft)
                  : null,
              child: const Text('Kiri atas'),
            ),
            PresetMenu(controller: controller, enabled: editable),
            OutlinedButton.icon(
              onPressed: editable ? controller.addRegion : null,
              icon: const Icon(Icons.add_box_outlined),
              label: const Text('Kotak'),
            ),
            OutlinedButton.icon(
              onPressed: editable && controller.regions.length > 1
                  ? controller.removeActiveRegion
                  : null,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus kotak'),
            ),
            FilterChip(
              label: const Text('Khusus video ini'),
              tooltip: 'Kotak berbeda hanya untuk video terpilih',
              selected: controller.hasOwnRegions,
              onSelected: editable ? controller.setOwnRegions : null,
            ),
            FilterChip(
              label: const Text('Pratinjau hasil'),
              selected: controller.showResult,
              onSelected: duration == null ? null : controller.setShowResult,
            ),
            FilledButton.icon(
              onPressed: controller.canStart ? controller.start : null,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Proses'),
            ),
            TextButton(
              onPressed: busy ? controller.cancel : null,
              child: const Text('Batal'),
            ),
          ],
        ),
      ],
    );
  }

  /// Menu di baris slider agar tidak mengurangi tinggi pratinjau.
  Widget _rangeMenu(bool editable) {
    final region = controller.regions[controller.activeRegion];
    final range = region.isTimed
        ? '${region.start == null ? 'awal' : formatTime(region.start!)} - '
              '${region.end == null ? 'akhir' : formatTime(region.end!)}'
        : null;
    return PopupMenuButton<VoidCallback>(
      enabled: editable,
      tooltip: 'Waktu kotak aktif',
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: controller.markStart,
          child: const Text('Mulai di sini'),
        ),
        PopupMenuItem(
          value: controller.markEnd,
          child: const Text('Akhiri di sini'),
        ),
        PopupMenuItem(
          value: controller.clearRange,
          enabled: region.isTimed,
          child: const Text('Sepanjang video'),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.timer_outlined),
            if (range != null) Text(' $range'),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}
