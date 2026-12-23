import 'dart:math' as math;

/// Kotak watermark dalam piksel video.
typedef PixelRect = ({int x, int y, int w, int h});

/// Kotak watermark sebagai rasio (0..1) terhadap ukuran video, sehingga
/// satu kotak bisa dipakai untuk video dengan resolusi berbeda.
class WmRegion {
  const WmRegion(this.x, this.y, this.w, this.h);

  static const topRight = WmRegion(0.75, 0.025, 0.24, 0.08);
  static const topLeft = WmRegion(0.03, 0.03, 0.17, 0.08);
  static const minSize = 0.01;

  final double x;
  final double y;
  final double w;
  final double h;

  /// `null` jika data bukan empat angka yang masuk akal.
  static WmRegion? fromJson(Object? json) {
    if (json is! List || json.length != 4) return null;
    if (json.any((v) => v is! num || v < 0 || v > 1)) return null;
    final [x, y, w, h] = [for (final v in json.cast<num>()) v.toDouble()];
    if (w < minSize || h < minSize) return null;
    return WmRegion(x, y, w, h);
  }

  List<double> toJson() => [x, y, w, h];

  WmRegion move(double dx, double dy) => WmRegion(
    (x + dx).clamp(0.0, 1.0 - w),
    (y + dy).clamp(0.0, 1.0 - h),
    w,
    h,
  );

  WmRegion resize(double dw, double dh) => WmRegion(
    x,
    y,
    (w + dw).clamp(minSize, math.max(minSize, 1.0 - x)),
    (h + dh).clamp(minSize, math.max(minSize, 1.0 - y)),
  );

  /// Filter `delogo` gagal jika kotak menyentuh tepi frame, jadi dijepit
  /// minimal 1 px dari setiap tepi.
  PixelRect toPixels(int videoWidth, int videoHeight) {
    final px = (x * videoWidth).round().clamp(1, videoWidth - 3);
    final py = (y * videoHeight).round().clamp(1, videoHeight - 3);
    final pw = (w * videoWidth).round().clamp(1, videoWidth - 1 - px);
    final ph = (h * videoHeight).round().clamp(1, videoHeight - 1 - py);
    return (x: px, y: py, w: pw, h: ph);
  }
}
