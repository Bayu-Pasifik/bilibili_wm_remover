import 'video_info.dart';
import 'wm_region.dart';

enum JobStatus { loading, ready, processing, done, failed, cancelled }

class VideoJob {
  VideoJob(this.path);

  final String path;
  VideoInfo? info;

  /// `null` berarti memakai kotak bersama.
  List<WmRegion>? ownRegions;
  JobStatus status = JobStatus.loading;
  double progress = 0;
  String? error;
  String? outputPath;

  /// Encoder GPU gagal sehingga diproses dengan CPU.
  bool usedCpuFallback = false;

  bool get canProcess => info != null && status != JobStatus.done;
}
