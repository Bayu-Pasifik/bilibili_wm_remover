import 'dart:math' as math;

/// Kotak watermark dalam piksel video.
typedef PixelRect = ({int x, int y, int w, int h});

/// Kotak watermark sebagai rasio (0..1) terhadap ukuran video, sehingga
/// satu kotak bisa dipakai untuk video dengan resolusi berbeda.
class WmRegion {
  const WmRegion(this.x, this.y, this.w, this.h, {this.start, this.end});

  static const topRight = WmRegion(0.75, 0.025, 0.24, 0.08);
  static const topLeft = WmRegion(0.03, 0.03, 0.17, 0.08);
  static const minSize = 0.01;

  final double x;
  final double y;
  final double w;
  final double h;

  /// Rentang waktu kotak aktif; `null` berarti dari awal / sampai akhir.
  final Duration? start;
  final Duration? end;

  @override
  bool operator ==(Object other) =>
      other is WmRegion &&
      other.x == x &&
      other.y == y &&
      other.w == w &&
      other.h == h &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(x, y, w, h, start, end);

  bool get isTimed => start != null || end != null;

  bool isActiveAt(Duration time) =>
      (start == null || time >= start!) && (end == null || time <= end!);

  WmRegion withRange(Duration? start, Duration? end) =>
      WmRegion(x, y, w, h, start: start, end: end);

  /// `null` jika data bukan empat angka (plus rentang opsional dalam ms)
  /// yang masuk akal.
  static WmRegion? fromJson(Object? json) {
    if (json is! List || (json.length != 4 && json.length != 6)) return null;
    final box = json.take(4);
    if (box.any((v) => v is! num || v < 0 || v > 1)) return null;
    final [x, y, w, h] = [for (final v in box.cast<num>()) v.toDouble()];
    if (w < minSize || h < minSize) return null;
    Duration? time(Object? ms) =>
        ms is int && ms >= 0 ? Duration(milliseconds: ms) : null;
    return WmRegion(
      x,
      y,
      w,
      h,
      start: json.length == 6 ? time(json[4]) : null,
      end: json.length == 6 ? time(json[5]) : null,
    );
  }

  List<Object?> toJson() => [
    x,
    y,
    w,
    h,
    if (isTimed) ...[start?.inMilliseconds, end?.inMilliseconds],
  ];

  WmRegion move(double dx, double dy) => WmRegion(
    (x + dx).clamp(0.0, 1.0 - w),
    (y + dy).clamp(0.0, 1.0 - h),
    w,
    h,
    start: start,
    end: end,
  );

  WmRegion resize(double dw, double dh) => WmRegion(
    x,
    y,
    (w + dw).clamp(minSize, math.max(minSize, 1.0 - x)),
    (h + dh).clamp(minSize, math.max(minSize, 1.0 - y)),
    start: start,
    end: end,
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
