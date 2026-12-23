import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../models/video_encoder.dart';
import '../models/video_job.dart';
import '../models/wm_preset.dart';
import '../models/wm_region.dart';
import '../services/desktop_actions.dart';
import '../services/ffmpeg_args.dart';
import '../services/ffmpeg_locator.dart';
import '../services/ffmpeg_service.dart';

class AppController extends ChangeNotifier {
  static const qualities = {
    16: 'Tinggi (CRF 16, file besar)',
    18: 'Seimbang (CRF 18)',
    23: 'Hemat (CRF 23, file kecil)',
  };

  AppController({
    FfmpegLocator? locator,
    this.onBatchFinished,
    this.revealFile = showInExplorer,
  }) : locator = locator ?? FfmpegLocator();

  /// Dipanggil setelah antrean selesai, tidak saat dibatalkan.
  final void Function(int done, int failed, String? lastOutput)?
  onBatchFinished;
  final Future<void> Function(String path) revealFile;

  final FfmpegLocator locator;
  FfmpegService? _service;
  bool initializing = false;
  bool _disposed = false;

  final List<VideoJob> jobs = [];
  VideoJob? selected;

  /// Berlaku untuk semua video yang tidak punya kotak sendiri.
  final List<WmRegion> sharedRegions = [WmRegion.topRight];

  /// Kotak yang sedang diedit: milik video terpilih atau kotak bersama.
  List<WmRegion> get regions => selected?.ownRegions ?? sharedRegions;
  int activeRegion = 0;
  final List<WmPreset> presets = [];

  Duration previewTime = Duration.zero;
  String? framePath;

  /// Frame yang sama setelah watermark dihapus, saat [showResult].
  String? resultPath;
  String? frameError;
  bool loadingFrame = false;
  bool showResult = false;
  int _frameRequest = 0;
  Directory? _temp;

  int crf = 18;
  String? outputDir;

  /// Pilihan pengguna; dipakai hanya jika ada di [encoders].
  VideoEncoder preferredEncoder = VideoEncoder.cpu;
  List<VideoEncoder> encoders = [VideoEncoder.cpu];
  VideoEncoder get encoder =>
      encoders.contains(preferredEncoder) ? preferredEncoder : VideoEncoder.cpu;
  bool busy = false;
  CancelToken? _cancel;

  /// Baru menulis pengaturan setelah [init] membacanya.
  bool _loaded = false;

  bool get hasFfmpeg => _service != null;
  String? get ffmpegDirectory => _service?.tools.directory;
  bool get canStart => !busy && hasFfmpeg && jobs.any((job) => job.canProcess);

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> init() async {
    initializing = true;
    _restore();
    notifyListeners();
    final tools = await locator.locate();
    if (tools != null) _service = FfmpegService(tools);
    initializing = false;
    notifyListeners();
    await _detectEncoders();
  }

  Future<void> _detectEncoders() async {
    final service = _service;
    if (service == null) return;
    encoders = await service.availableEncoders();
    notifyListeners();
  }

  void _restore() {
    final data = locator.settings.read();
    if (data['crf'] case final int value when qualities.containsKey(value)) {
      crf = value;
    }
    preferredEncoder =
        VideoEncoder.values.asNameMap()[data['encoder']] ?? preferredEncoder;
    if (data['outputDir'] case final String dir
        when Directory(dir).existsSync()) {
      outputDir = dir;
    }
    if (data['regions'] case final List list) {
      final saved = [for (final item in list) ?WmRegion.fromJson(item)];
      if (saved.isNotEmpty) {
        sharedRegions
          ..clear()
          ..addAll(saved);
      }
    }
    if (data['presets'] case final List list) {
      presets.addAll([for (final item in list) ?WmPreset.fromJson(item)]);
    }
    _loaded = true;
  }

  void _save(Map<String, Object?> changes) {
    if (!_loaded) return;
    try {
      locator.settings.update(changes);
    } on FileSystemException catch (e) {
      debugPrint('Gagal menyimpan pengaturan: $e');
    }
  }

  /// Dipanggil setelah kotak selesai digeser, bukan di setiap gerakan.
  void saveRegions() => _save({
    'regions': [
      for (final r in sharedRegions) r.withRange(null, null).toJson(),
    ],
  });

  bool get hasOwnRegions => selected?.ownRegions != null;

  /// Saat dinyalakan, kotak khusus dimulai dari salinan kotak bersama.
  void setOwnRegions(bool value) {
    final job = selected;
    if (busy || job == null) return;
    job.ownRegions = value ? List.of(sharedRegions) : null;
    activeRegion = 0;
    _regionsChanged();
  }

  /// `false` jika folder tidak berisi ffmpeg dan ffprobe.
  Future<bool> useFfmpegDirectory(String dir) async {
    final tools = await locator.inDirectory(dir);
    if (tools == null) return false;
    _service = FfmpegService(tools);
    locator.saveDirectory(dir);
    notifyListeners();
    await _detectEncoders();
    return true;
  }

  Future<void> addFiles(List<String> paths) async {
    final service = _service;
    if (service == null) return;
    final added = <VideoJob>[];
    for (final path in paths) {
      if (jobs.any((job) => p.equals(job.path, path))) continue;
      final job = VideoJob(path);
      jobs.add(job);
      added.add(job);
    }
    notifyListeners();
    for (final job in added) {
      try {
        job.info = await service.probe(job.path);
        job.status = JobStatus.ready;
      } catch (e) {
        job.status = JobStatus.failed;
        job.error = '$e';
      }
      notifyListeners();
      if (selected == null && job.info != null) await select(job);
    }
  }

  Future<void> remove(VideoJob job) async {
    if (busy) return;
    jobs.remove(job);
    if (selected == job) {
      selected = null;
      framePath = null;
      resultPath = null;
      final next = jobs.where((j) => j.info != null).firstOrNull;
      if (next != null) return select(next);
    }
    notifyListeners();
  }

  Future<void> select(VideoJob job) {
    selected = job;
    activeRegion = 0;
    framePath = null;
    resultPath = null;
    showResult = false;
    final duration = job.info?.duration ?? Duration.zero;
    previewTime = duration * 0.1;
    notifyListeners();
    return loadFrame();
  }

  void setPreviewTime(Duration time) {
    previewTime = time;
    notifyListeners();
  }

  Future<void> setShowResult(bool value) {
    showResult = value;
    notifyListeners();
    return loadFrame();
  }

  /// Hanya permintaan terakhir yang dipakai, agar slider cepat tetap benar.
  Future<void> loadFrame() async {
    final service = _service;
    final job = selected;
    final info = job?.info;
    if (service == null || job == null || info == null) return;

    final request = ++_frameRequest;
    loadingFrame = true;
    frameError = null;
    notifyListeners();
    try {
      final temp = _temp ??= await Directory.systemTemp.createTemp('wm_frame');
      final original = p.join(temp.path, 'frame_$request.png');
      await service.extractFrame(
        input: job.path,
        time: previewTime,
        output: original,
      );
      String? result;
      if (showResult) {
        final filter = previewFilter(
          regions,
          info.width,
          info.height,
          previewTime,
        );
        // Tanpa kotak aktif pada waktu ini, hasilnya sama dengan aslinya.
        result = original;
        if (filter != null) {
          result = p.join(temp.path, 'result_$request.png');
          await service.extractFrame(
            input: job.path,
            time: previewTime,
            output: result,
            filter: filter,
          );
        }
      }
      if (request != _frameRequest) return;
      framePath = original;
      resultPath = result;
    } catch (e) {
      if (request != _frameRequest) return;
      framePath = null;
      resultPath = null;
      frameError = '$e';
    }
    loadingFrame = false;
    notifyListeners();
  }

  void selectRegion(int index) {
    activeRegion = index;
    notifyListeners();
  }

  void setRegion(int index, WmRegion region) {
    if (busy) return;
    regions[index] = region;
    activeRegion = index;
    notifyListeners();
  }

  void addRegion() {
    if (busy) return;
    regions.add(const WmRegion(0.4, 0.45, 0.2, 0.1));
    activeRegion = regions.length - 1;
    _regionsChanged();
  }

  void removeActiveRegion() {
    if (busy || regions.length <= 1) return;
    regions.removeAt(activeRegion);
    activeRegion = 0;
    _regionsChanged();
  }

  void applyPreset(WmRegion preset) {
    if (busy) return;
    final old = regions[activeRegion];
    regions[activeRegion] = preset.withRange(old.start, old.end);
    _regionsChanged();
  }

  /// Rentang waktu kotak aktif. Batas yang bertabrakan dilepas.
  void markStart() {
    final region = regions[activeRegion];
    final end = region.end;
    _setRange(previewTime, end != null && end <= previewTime ? null : end);
  }

  void markEnd() {
    final start = regions[activeRegion].start;
    _setRange(
      start != null && start >= previewTime ? null : start,
      previewTime,
    );
  }

  void clearRange() => _setRange(null, null);

  void _setRange(Duration? start, Duration? end) {
    if (busy) return;
    regions[activeRegion] = regions[activeRegion].withRange(start, end);
    _regionsChanged();
  }

  /// Nama yang sama menimpa preset lama.
  void savePreset(String name) {
    final preset = WmPreset(name, List.of(regions));
    final index = presets.indexWhere((item) => item.name == name);
    index < 0 ? presets.add(preset) : presets[index] = preset;
    _savePresets();
  }

  void deletePreset(String name) {
    presets.removeWhere((item) => item.name == name);
    _savePresets();
  }

  void _savePresets() {
    _save({
      'presets': [for (final item in presets) item.toJson()],
    });
    notifyListeners();
  }

  void applySaved(WmPreset preset) {
    if (busy) return;
    regions
      ..clear()
      ..addAll(preset.regions);
    activeRegion = 0;
    _regionsChanged();
  }

  void _regionsChanged() {
    saveRegions();
    if (showResult) unawaited(loadFrame());
    notifyListeners();
  }

  void setCrf(int value) {
    crf = value;
    _save({'crf': value});
    notifyListeners();
  }

  void setEncoder(VideoEncoder value) {
    preferredEncoder = value;
    _save({'encoder': value.name});
    notifyListeners();
  }

  void setOutputDir(String? dir) {
    outputDir = dir;
    _save({'outputDir': dir});
    notifyListeners();
  }

  Future<void> start() async {
    final service = _service;
    if (service == null || !canStart) return;
    busy = true;
    final token = _cancel = CancelToken();
    final shared = List<WmRegion>.of(sharedRegions);
    var done = 0;
    var failed = 0;
    String? lastOutput;

    for (final job in jobs.where((job) => job.canProcess).toList()) {
      if (token.isCancelled) break;
      job
        ..status = JobStatus.processing
        ..progress = 0
        ..error = null;
      notifyListeners();
      try {
        final output = outputPathFor(
          job.path,
          outputDir: outputDir,
          exists: (path) => File(path).existsSync(),
        );
        final wanted = encoder;
        final used = await service.process(
          input: job.path,
          output: output,
          regions: job.ownRegions ?? shared,
          info: job.info!,
          crf: crf,
          encoder: wanted,
          cancel: token,
          onProgress: (value) {
            job.progress = value;
            notifyListeners();
          },
        );
        job
          ..status = JobStatus.done
          ..outputPath = output
          ..usedCpuFallback = used != wanted;
        done++;
        lastOutput = output;
      } on FfmpegCancelled {
        job.status = JobStatus.cancelled;
      } catch (e) {
        job
          ..status = JobStatus.failed
          ..error = '$e';
        failed++;
      }
      notifyListeners();
    }

    busy = false;
    _cancel = null;
    notifyListeners();
    if (!_disposed && !token.isCancelled) {
      onBatchFinished?.call(done, failed, lastOutput);
    }
  }

  void cancel() => _cancel?.cancel();

  @override
  void dispose() {
    _disposed = true;
    cancel();
    try {
      _temp?.deleteSync(recursive: true);
    } on FileSystemException {
      // Folder temp yang masih terkunci dibiarkan untuk dibersihkan OS.
    }
    super.dispose();
  }
}
