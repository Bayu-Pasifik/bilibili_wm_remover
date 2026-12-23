class VideoInfo {
  const VideoInfo({
    required this.width,
    required this.height,
    required this.duration,
    required this.hasAudio,
  });

  /// Ukuran sesuai tampilan (rotasi metadata sudah diperhitungkan).
  final int width;
  final int height;
  final Duration duration;
  final bool hasAudio;
}
