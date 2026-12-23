import 'dart:convert';
import 'dart:io';

import 'package:bilibili_wm_remover/services/release_info.dart';
import 'package:bilibili_wm_remover/services/update_service.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HttpServer server;
  late Directory temp;
  final payload = List<int>.generate(100000, (i) => i % 251);
  var checksum = '';

  Uri url(String path) => Uri.parse('http://127.0.0.1:${server.port}/$path');

  setUp(() async {
    temp = Directory.systemTemp.createTempSync('wm upd ');
    checksum = sha256.convert(payload).toString();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      final response = request.response;
      switch (request.uri.path) {
        case '/zip':
          response.contentLength = payload.length;
          response.add(payload);
        case '/sum':
          response.write('$checksum  $packageName\n');
        case '/latest':
          response.write(
            jsonEncode({
              'tag_name': 'v2.0.0',
              'html_url': '${url('page')}',
              'assets': [
                {
                  'name': packageName,
                  'browser_download_url': '${url('zip')}',
                },
                {
                  'name': '$packageName.sha256',
                  'browser_download_url': '${url('sum')}',
                },
              ],
            }),
          );
        default:
          response.statusCode = 404;
      }
      response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
    temp.deleteSync(recursive: true);
  });

  test('ambil rilis lalu unduh dengan progress', () async {
    final service = UpdateService(latestUrl: url('latest'));
    final release = (await service.fetchLatest())!;
    final progress = <double>[];
    final file = await service.download(
      release,
      temp,
      onProgress: progress.add,
    );
    expect(file.readAsBytesSync(), payload);
    expect(progress.last, 1);
  });

  test('checksum salah: file dibuang', () async {
    final service = UpdateService(latestUrl: url('latest'));
    final release = (await service.fetchLatest())!;
    checksum = '0' * 64;
    await expectLater(
      service.download(release, temp),
      throwsA(isA<UpdateException>()),
    );
    expect(temp.listSync(), isEmpty);
  });

  test('belum ada rilis, dan HTTP biasa ditolak', () async {
    expect(await UpdateService(latestUrl: url('x')).fetchLatest(), isNull);
    expect(
      UpdateService(latestUrl: Uri.parse('http://example.com')).fetchLatest(),
      throwsA(isA<UpdateException>()),
    );
  });
}
