import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';

/// Frame pratinjau dengan kotak watermark yang bisa digeser dan diubah
/// ukurannya (pegangan di pojok kanan bawah).
class PreviewCanvas extends StatelessWidget {
  const PreviewCanvas({super.key, required this.controller});

  static const handleSize = 14.0;

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final info = controller.selected?.info;
    if (info == null) {
      return const Center(child: Text('Tambah video untuk melihat pratinjau'));
    }
    final frame = controller.framePath;
    return Center(
      child: AspectRatio(
        aspectRatio: info.width / info.height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black,
                    child: frame == null
                        ? null
                        : Image.file(
                            File(frame),
                            fit: BoxFit.fill,
                            gaplessPlayback: true,
                          ),
                  ),
                ),
                if (!controller.showResult)
                  for (var i = 0; i < controller.regions.length; i++)
                    _box(context, i, size),
                if (controller.loadingFrame)
                  const Center(child: CircularProgressIndicator()),
                if (controller.frameError != null)
                  Center(
                    child: Text(
                      controller.frameError!,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _box(BuildContext context, int index, Size size) {
    final region = controller.regions[index];
    final base = index == controller.activeRegion ? Colors.amber : Colors.white;
    // Pudar jika kotak tidak aktif pada waktu pratinjau.
    final color = region.isActiveAt(controller.previewTime)
        ? base
        : base.withValues(alpha: 0.35);
    return Positioned(
      key: ValueKey('region-$index'),
      left: region.x * size.width,
      top: region.y * size.height,
      width: region.w * size.width,
      height: region.h * size.height,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTapDown: (_) => controller.selectRegion(index),
              onPanEnd: (_) => controller.saveRegions(),
              onPanUpdate: (details) => controller.setRegion(
                index,
                controller.regions[index].move(
                  details.delta.dx / size.width,
                  details.delta.dy / size.height,
                ),
              ),
              child: MouseRegion(
                cursor: SystemMouseCursors.move,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: color.a * 0.15),
                    border: Border.all(color: color, width: 2),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            width: handleSize,
            height: handleSize,
            child: GestureDetector(
              key: ValueKey('handle-$index'),
              onPanEnd: (_) => controller.saveRegions(),
              onPanUpdate: (details) => controller.setRegion(
                index,
                controller.regions[index].resize(
                  details.delta.dx / size.width,
                  details.delta.dy / size.height,
                ),
              ),
              child: MouseRegion(
                cursor: SystemMouseCursors.resizeDownRight,
                child: ColoredBox(color: color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
