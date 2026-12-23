import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:local_notifier/local_notifier.dart';

String batchSummary(int done, int failed) => failed == 0
    ? '$done video berhasil.'
    : '$done video berhasil, $failed gagal.';

/// Membuka Explorer dengan [path] terpilih.
Future<void> showInExplorer(String path) async {
  await Process.start('explorer.exe', ['/select,', path]);
}

/// Notifikasi Windows. Kegagalan hanya dicatat: video tetap sudah diproses.
Future<void> showNotification(
  String title,
  String body, {
  VoidCallback? onClick,
  String appName = 'Bilibili WM Remover',
}) async {
  try {
    // Windows mewajibkan pintasan Start Menu untuk notifikasi; dibuat di sini.
    await localNotifier.setup(appName: appName);
    final notification = LocalNotification(title: title, body: body)
      ..onClick = onClick;
    await notification.show();
  } catch (e) {
    debugPrint('Gagal menampilkan notifikasi: $e');
  }
}
