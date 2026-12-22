// Package imports:
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:shelf/shelf.dart' as shelf;

// Project imports:
import '../../../foundation/filesystem.dart';

const _kChecksumHeader = 'X-File-Checksum';
const _kMissingDatabase = 'Database file not found';

final class SourceDatabaseNotFound implements Exception {
  const SourceDatabaseNotFound();
}

Future<shelf.Response> createDbStreamResponse({
  required AppFileSystem fs,
  required String filePath,
  required String fileName,
  String contentType = 'application/octet-stream',
  String checksumHeader = _kChecksumHeader,
}) async {
  if (!fs.fileExistsSync(filePath)) {
    return shelf.Response.notFound(_kMissingDatabase);
  }

  // Calculate checksum by consuming the file stream.
  final hash = await sha256.bind(fs.openRead(filePath)).single;
  final checksum = hash.toString();

  // Reopen file stream since the previous stream was consumed.
  final fileStream = fs.openRead(filePath);

  return shelf.Response.ok(
    fileStream,
    headers: {
      'Content-Type': contentType,
      'Content-Disposition': 'attachment; filename="$fileName"',
      checksumHeader: checksum,
    },
  );
}

Future<void> downloadAndReplaceDb({
  required AppFileSystem fs,
  required Dio dio,
  required String url,
  required String filePath,
  String checksumHeader = _kChecksumHeader,
}) async {
  final Response<ResponseBody> response;
  try {
    response = await dio.get<ResponseBody>(
      url,
      options: Options(responseType: ResponseType.stream),
    );
  } on DioException catch (error) {
    // 4.6.x also uses 404 for unknown routes. Only a missing database
    // means the sender has no data for this category.
    final body = error.response?.data;
    if (error.response?.statusCode == 404 && body is ResponseBody) {
      final bytes = await body.stream
          .expand((chunk) => chunk)
          .take(_kMissingDatabase.length + 1)
          .toList();
      if (String.fromCharCodes(bytes) == _kMissingDatabase) {
        throw const SourceDatabaseNotFound();
      }
    }
    rethrow;
  }

  // Retrieve expected checksum from headers.
  final expectedChecksum = response.headers.value(checksumHeader);
  if (expectedChecksum == null) {
    throw Exception('No checksum provided in header.');
  }

  final tempFilePath = '$filePath.tmp';
  final sink = await fs.openWrite(tempFilePath);
  try {
    await sink.addStream(response.data!.stream);
  } finally {
    await sink.close();
  }

  final checksum = await computeFileChecksum(fs: fs, filePath: tempFilePath);
  if (checksum != expectedChecksum) {
    if (fs.fileExistsSync(tempFilePath)) {
      await fs.deleteFile(tempFilePath);
    }
    throw Exception('Database file is corrupted');
  }

  if (fs.fileExistsSync(filePath)) {
    await fs.deleteFile(filePath);
  }

  await fs.renameFile(tempFilePath, filePath);
}

Future<String> computeFileChecksum({
  required AppFileSystem fs,
  required String filePath,
}) async {
  final digest = await sha256.bind(fs.openRead(filePath)).single;
  return digest.toString();
}
