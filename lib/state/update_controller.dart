import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../services/release_info.dart';
import '../services/update_installer.dart';
import '../services/update_service.dart';

enum UpdateStatus { idle, checking, upToDate, available, downloading, failed }

class UpdateController extends ChangeNotifier {
  UpdateController({
    UpdateService? service,
    UpdateInstaller? installer,
    Future<String> Function()? currentVersion,
    void Function()? quit,
  }) : service = service ?? UpdateService(),
       installer = installer ?? UpdateInstaller(),
       _readVersion = currentVersion ?? _packageVersion,
       _quit = quit ?? (() => exit(0));

  final UpdateService service;
  final UpdateInstaller installer;
  final Future<String> Function() _readVersion;
  final void Function() _quit;

  UpdateStatus status = UpdateStatus.idle;
  String? currentVersion;

  /// Terisi hanya jika ada versi yang lebih baru.
  ReleaseInfo? release;
  double progress = 0;
  String? message;
  bool dismissed = false;

  static Future<String> _packageVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  bool get working =>
      status == UpdateStatus.checking || status == UpdateStatus.downloading;

  Future<void> check() async {
    if (working) return;
    _set(UpdateStatus.checking);
    try {
      final current = currentVersion ??= await _readVersion();
      final latest = await service.fetchLatest();
      if (latest != null && isNewer(latest.version, current)) {
        release = latest;
        dismissed = false;
        _set(UpdateStatus.available);
      } else {
        release = null;
        _set(UpdateStatus.upToDate);
      }
    } catch (e) {
      _set(UpdateStatus.failed, 'Gagal cek update: $e');
    }
  }

  /// [isBusy] mencegah aplikasi ditutup saat video sedang diproses.
  Future<void> install({required bool Function() isBusy}) async {
    final target = release;
    if (target == null || working || isBusy()) return;
    if (!installer.canWrite) {
      _set(
        UpdateStatus.available,
        'Folder aplikasi tidak bisa ditulis. Unduh manual: ${target.pageUrl}',
      );
      return;
    }
    progress = 0;
    _set(UpdateStatus.downloading);
    try {
      final work = await Directory.systemTemp.createTemp('wm_update');
      final zip = await service.download(
        target,
        work,
        onProgress: (value) {
          progress = value;
          notifyListeners();
        },
      );
      final arguments = await installer.prepare(zip, work, appId: pid);
      if (isBusy()) {
        _set(
          UpdateStatus.available,
          'Tunggu pemrosesan video selesai, lalu klik Perbarui lagi.',
        );
        return;
      }
      await installer.launch(arguments);
      _quit();
    } catch (e) {
      _set(UpdateStatus.available, 'Update gagal: $e');
    }
  }

  void dismiss() {
    dismissed = true;
    notifyListeners();
  }

  void _set(UpdateStatus next, [String? text]) {
    status = next;
    message = text;
    notifyListeners();
  }
}
