import 'video_info.dart';

enum JobStatus { loading, ready, processing, done, failed, cancelled }

class VideoJob {
  VideoJob(this.path);

  final String path;
  VideoInfo? info;
  JobStatus status = JobStatus.loading;
  double progress = 0;
  String? error;
  String? outputPath;

  bool get canProcess => info != null && status != JobStatus.done;
}
