import 'package:path/path.dart' as p;

const videoExtensions = ['mp4', 'mkv', 'flv', 'mov', 'webm'];

/// Menyaring file video dari daftar path (mis. hasil drag & drop).
List<String> videoPaths(Iterable<String> paths) => [
  for (final path in paths)
    if (videoExtensions.contains(
      p.extension(path).replaceFirst('.', '').toLowerCase(),
    ))
      path,
];
