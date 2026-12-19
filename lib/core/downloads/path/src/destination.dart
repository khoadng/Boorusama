// Package imports:
import 'package:path/path.dart' as p;

/// A download name always identifies a single file within the selected directory.
class DownloadDestination {
  DownloadDestination({required String directory, required String filename})
    : directory = p.absolute(directory),
      filename = _sanitizeFilename(filename);

  final String directory;
  final String filename;

  String get path => p.join(directory, filename);

  static String _sanitizeFilename(String filename) {
    if (filename.isEmpty || filename.contains('\x00')) {
      throw const FormatException('Invalid download filename');
    }
    // The background downloader treats '?' as a request for a server name.
    if (filename == '.' || filename == '..' || filename == '?') return '_';
    final name = filename.replaceAll(RegExp(r'[/\\]'), '_');
    return p.style == p.Style.windows ? name.replaceAll(':', '_') : name;
  }
}
