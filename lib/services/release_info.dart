import 'dart:convert';

const packageName = 'bilibili_wm_remover-windows-x64.zip';

class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.notes,
    required this.zipUrl,
    required this.checksumUrl,
    required this.pageUrl,
  });

  final String version;
  final String notes;
  final Uri zipUrl;
  final Uri checksumUrl;
  final Uri pageUrl;
}

/// `v1.2.3` atau `1.2.3+4` menjadi `[1, 2, 3]`; `null` jika bukan versi.
List<int>? parseVersion(String text) {
  final match = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)(\+\d+)?$').firstMatch(text);
  if (match == null) return null;
  return [for (var i = 1; i <= 3; i++) int.parse(match[i]!)];
}

bool isNewer(String candidate, String current) {
  final a = parseVersion(candidate);
  final b = parseVersion(current);
  if (a == null || b == null) return false;
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

/// Membaca respons `releases/latest`. `null` jika rilis tidak layak dipasang.
ReleaseInfo? parseRelease(String json) {
  final data = jsonDecode(json) as Map<String, dynamic>;
  if (data['draft'] == true || data['prerelease'] == true) return null;
  final tag = data['tag_name'] as String? ?? '';
  if (parseVersion(tag) == null) return null;

  final assets = {
    for (final asset in (data['assets'] as List? ?? const []))
      (asset as Map)['name'] as String: Uri.parse(
        asset['browser_download_url'] as String,
      ),
  };
  final zip = assets[packageName];
  final checksum = assets['$packageName.sha256'];
  if (zip == null || checksum == null) return null;

  return ReleaseInfo(
    version: tag.replaceFirst('v', ''),
    notes: data['body'] as String? ?? '',
    zipUrl: zip,
    checksumUrl: checksum,
    pageUrl: Uri.parse(data['html_url'] as String),
  );
}
