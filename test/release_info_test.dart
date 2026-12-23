import 'dart:convert';

import 'package:bilibili_wm_remover/services/release_info.dart';
import 'package:flutter_test/flutter_test.dart';

String release({String tag = 'v1.2.0', bool pre = false, List<String>? names}) =>
    jsonEncode({
      'tag_name': tag,
      'prerelease': pre,
      'body': 'catatan',
      'html_url': 'https://example.com/r',
      'assets': [
        for (final name in names ?? [packageName, '$packageName.sha256'])
          {'name': name, 'browser_download_url': 'https://example.com/$name'},
      ],
    });

void main() {
  test('perbandingan versi', () {
    expect(isNewer('1.0.1', '1.0.0'), isTrue);
    expect(isNewer('v1.10.0', '1.9.9'), isTrue);
    expect(isNewer('1.0.0', '1.0.0+5'), isFalse);
    expect(isNewer('0.9.0', '1.0.0'), isFalse);
    expect(isNewer('abc', '1.0.0'), isFalse);
  });

  test('rilis lengkap dibaca', () {
    final info = parseRelease(release())!;
    expect((info.version, info.notes), ('1.2.0', 'catatan'));
    expect(info.zipUrl.path, '/$packageName');
  });

  test('rilis tidak layak diabaikan', () {
    expect(parseRelease(release(pre: true)), isNull);
    expect(parseRelease(release(tag: 'nightly')), isNull);
    expect(parseRelease(release(names: [packageName])), isNull);
  });
}
