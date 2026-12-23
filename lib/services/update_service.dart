import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'release_info.dart';

class UpdateException implements Exception {
  const UpdateException(this.message);
  final String message;

  @override
  String toString() => message;
}

class UpdateService {
  UpdateService({Uri? latestUrl}) : latestUrl = latestUrl ?? defaultUrl;

  static final defaultUrl = Uri.parse(
    'https://api.github.com/repos/Bayu-Pasifik/bilibili_wm_remover'
    '/releases/latest',
  );

  final Uri latestUrl;

  /// `null` jika belum ada rilis yang bisa dipasang.
  Future<ReleaseInfo?> fetchLatest() => _withClient((client) async {
    final response = await _get(client, latestUrl);
    if (response.statusCode == 404) return null;
    _expectOk(response);
    return parseRelease(await response.transform(utf8.decoder).join());
  });

  /// Mengunduh paket ke [dir] dan mencocokkan SHA-256.
  Future<File> download(
    ReleaseInfo release,
    Directory dir, {
    void Function(double progress)? onProgress,
  }) => _withClient((client) async {
    final checksum = await _get(client, release.checksumUrl);
    _expectOk(checksum);
    final expected = (await checksum.transform(utf8.decoder).join())
        .trim()
        .split(RegExp(r'\s+'))
        .first
        .toLowerCase();

    final response = await _get(client, release.zipUrl);
    _expectOk(response);
    final file = File(p.join(dir.path, packageName));
    final sink = file.openWrite();
    var received = 0;
    try {
      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        if (response.contentLength > 0) {
          onProgress?.call(received / response.contentLength);
        }
      }
    } finally {
      await sink.close();
    }

    final actual = (await sha256.bind(file.openRead()).first).toString();
    if (actual != expected) {
      await file.delete();
      throw const UpdateException('Checksum tidak cocok, unduhan dibuang.');
    }
    return file;
  });

  Future<T> _withClient<T>(Future<T> Function(HttpClient) run) async {
    final client = HttpClient()
      ..userAgent = 'bilibili-wm-remover'
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      return await run(client);
    } finally {
      client.close(force: true);
    }
  }

  Future<HttpClientResponse> _get(HttpClient client, Uri url) async {
    // HTTP polos hanya diterima untuk server lokal (pengujian).
    if (url.scheme != 'https' && url.host != '127.0.0.1') {
      throw const UpdateException('Alamat update harus HTTPS.');
    }
    return (await client.getUrl(url)).close();
  }

  void _expectOk(HttpClientResponse response) {
    if (response.statusCode != 200) {
      throw UpdateException('Server menjawab ${response.statusCode}.');
    }
  }
}
