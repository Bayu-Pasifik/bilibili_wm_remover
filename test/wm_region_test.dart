import 'package:bilibili_wm_remover/models/wm_region.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rasio diubah ke piksel', () {
    const r = WmRegion(0.5, 0.1, 0.25, 0.2);
    expect(r.toPixels(1920, 1080), (x: 960, y: 108, w: 480, h: 216));
  });

  test('kotak dijepit 1 px dari tepi', () {
    expect(const WmRegion(0, 0, 1, 1).toPixels(100, 50), (
      x: 1,
      y: 1,
      w: 98,
      h: 48,
    ));
    final r = const WmRegion(1, 1, 0.5, 0.5).toPixels(100, 50);
    expect(r.x + r.w, lessThanOrEqualTo(99));
    expect(r.y + r.h, lessThanOrEqualTo(49));
  });

  test('geser dan ubah ukuran tetap di dalam frame', () {
    const r = WmRegion(0.5, 0.5, 0.2, 0.2);
    final moved = r.move(1, -1);
    expect(moved.x, closeTo(0.8, 1e-9));
    expect(moved.y, 0);
    final big = r.resize(1, -1);
    expect(big.w, closeTo(0.5, 1e-9));
    expect(big.h, WmRegion.minSize);
  });
}
