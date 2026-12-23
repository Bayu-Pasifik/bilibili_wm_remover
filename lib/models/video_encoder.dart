/// Encoder H.264: CPU (libx264) atau GPU bawaan ffmpeg.
enum VideoEncoder {
  cpu('CPU (libx264)', 'libx264'),
  nvenc('GPU NVIDIA (NVENC)', 'h264_nvenc'),
  qsv('GPU Intel (Quick Sync)', 'h264_qsv'),
  amf('GPU AMD (AMF)', 'h264_amf');

  const VideoEncoder(this.label, this.codec);

  final String label;
  final String codec;

  /// Argumen codec; [quality] memakai skala CRF.
  List<String> args(int quality) => [
    '-c:v',
    codec,
    ...switch (this) {
      cpu => ['-crf', '$quality', '-preset', 'medium'],
      nvenc => ['-preset', 'p5', '-rc', 'vbr', '-cq', '$quality', '-b:v', '0'],
      qsv => ['-preset', 'medium', '-global_quality', '$quality'],
      amf => [
        '-quality',
        'quality',
        '-rc',
        'cqp',
        '-qp_i',
        '$quality',
        '-qp_p',
        '$quality',
      ],
    },
  ];
}
