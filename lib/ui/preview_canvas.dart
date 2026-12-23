import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/wm_region.dart';
import '../state/app_controller.dart';

/// Frame pratinjau dengan kotak watermark yang bisa digeser dan diubah
/// ukurannya (pegangan di pojok kanan bawah).
class PreviewCanvas extends StatefulWidget {
  const PreviewCanvas({super.key, required this.controller});

  static const handleSize = 14.0;

  final AppController controller;

  @override
  State<PreviewCanvas> createState() => _PreviewCanvasState();
}

class _PreviewCanvasState extends State<PreviewCanvas> {
  /// Posisi garis pembanding: kiri asli, kanan hasil.
  double _divider = 0.5;

  /// Kotak yang sedang diperbesar; disimpan agar tampilan tidak ikut bergeser
  /// saat kotaknya digeser.
  WmRegion? _zoom;

  AppController get controller => widget.controller;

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
            final result = controller.showResult ? controller.resultPath : null;
            return Stack(
              children: [
                Positioned.fill(
                  child: _zoomed(
                    size,
                    Stack(
                      children: [
                        Positioned.fill(child: _image(frame)),
                        if (!controller.showResult)
                          for (var i = 0; i < controller.regions.length; i++)
                            _box(context, i, size),
                      ],
                    ),
                  ),
                ),
                if (result != null) ..._comparison(size, result),
                if (controller.loadingFrame)
                  const Center(child: CircularProgressIndicator()),
                if (controller.frameError != null)
                  Center(
                    child: Text(
                      controller.frameError!,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: IconButton.filledTonal(
                    icon: Icon(_zoom == null ? Icons.zoom_in : Icons.zoom_out),
                    tooltip: _zoom == null
                        ? 'Perbesar kotak aktif'
                        : 'Tampilkan seluruh frame',
                    onPressed: () => setState(
                      () => _zoom = _zoom == null
                          ? controller.regions[controller.activeRegion]
                          : null,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _image(String? path) => ColoredBox(
    color: Colors.black,
    child: path == null
        ? null
        : Image.file(File(path), fit: BoxFit.fill, gaplessPlayback: true),
  );

  /// Memperbesar isi di sekitar [_zoom] tanpa memperlihatkan area kosong.
  Widget _zoomed(Size size, Widget child) {
    final target = _zoom;
    if (target == null) return child;
    final scale = (0.6 / math.max(target.w, target.h)).clamp(1.5, 5.0);
    double offset(double center, double length) =>
        ((0.5 - center * scale) * length).clamp((1 - scale) * length, 0.0);
    return ClipRect(
      child: Transform(
        transform: Matrix4.identity()
          ..translateByDouble(
            offset(target.x + target.w / 2, size.width),
            offset(target.y + target.h / 2, size.height),
            0,
            1,
          )
          ..scaleByDouble(scale, scale, 1, 1),
        child: child,
      ),
    );
  }

  List<Widget> _comparison(Size size, String result) {
    final x = _divider * size.width;
    void move(double dx) =>
        setState(() => _divider = (dx / size.width).clamp(0.0, 1.0));
    return [
      Positioned.fill(
        child: ClipRect(
          clipper: _RightOf(x),
          child: _zoomed(size, SizedBox.expand(child: _image(result))),
        ),
      ),
      Positioned(
        left: x - 1,
        top: 0,
        bottom: 0,
        width: 2,
        child: const ColoredBox(
          key: ValueKey('compare-line'),
          color: Colors.amber,
        ),
      ),
      // Di bawah agar tidak menutupi watermark yang biasanya di pojok atas.
      const Positioned(left: 56, bottom: 8, child: _Label('Asli')),
      const Positioned(right: 8, bottom: 8, child: _Label('Hasil')),
      // Garis bisa digeser dari mana saja pada gambar.
      Positioned.fill(
        child: MouseRegion(
          cursor: SystemMouseCursors.resizeLeftRight,
          child: GestureDetector(
            key: const ValueKey('compare-area'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => move(details.localPosition.dx),
            onHorizontalDragUpdate: (details) => move(details.localPosition.dx),
          ),
        ),
      ),
    ];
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
            width: PreviewCanvas.handleSize,
            height: PreviewCanvas.handleSize,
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

/// Hanya memperlihatkan bagian di kanan garis pembanding.
class _RightOf extends CustomClipper<Rect> {
  const _RightOf(this.x);

  final double x;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(x, 0, size.width, size.height);

  @override
  bool shouldReclip(_RightOf old) => old.x != x;
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black54,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Text(text, style: const TextStyle(color: Colors.white)),
    ),
  );
}
