// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:coreutils/coreutils.dart';
import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';

// Project imports:
import '../../../../errors/types.dart';

typedef DataFetcher<T> = Future<T> Function();

bool _isHandshakeException(Object? error) {
  final errorStr = error.toString().toLowerCase();
  return errorStr.contains('handshake') ||
      errorStr.contains('ssl_error') ||
      errorStr.contains('err_ssl_') ||
      errorStr.contains('tlsv1_alert');
}

bool _isCertificateException(Object? error) {
  final errorStr = error.toString().toLowerCase();
  return errorStr.contains('certificate') || errorStr.contains('cert_');
}

String _encodeJson(Object json) =>
    jsonEncode(json, toEncodable: (value) => '$value');

TaskEither<BooruError, T> tryFetchRemoteData<T>({
  required DataFetcher<T> fetcher,
}) => TaskEither.tryCatch(
  () => fetcher(),
  (error, stackTrace) => switch (error) {
    DioException(:final response?) => ServerError(
      httpStatusCode: response.statusCode,
      code: switch (response.data) {
        {'code': final String code} => code,
        _ => null,
      },
      message: switch (response.data) {
        final String s => s,
        {'message': final String s} => s,
        final Map<dynamic, dynamic> json => _encodeJson(json),
        final List<dynamic> json => _encodeJson(json),
        final other => '$other',
      },
    ),
    AuthenticationFailure(:final message) => ServerError(
      httpStatusCode: 401,
      message: message,
    ),
    DioException(:final error?) when _isCertificateException(error) => AppError(
      type: AppErrorType.certificateError,
      message: error.toString(),
    ),
    DioException(:final error?) when _isHandshakeException(error) => AppError(
      type: AppErrorType.handshakeFailed,
      message: error.toString(),
    ),
    DioException() => AppError(
      type: AppErrorType.cannotReachServer,
      message: error.toString(),
    ),
    _ => AppError(
      type: AppErrorType.loadDataFromServerFailed,
      message: error.toString(),
    ),
  },
);

abstract interface class AppHttpHeaders {
  static const cookieHeader = 'cookie';
  static const contentLengthHeader = 'content-length';
  static const userAgentHeader = 'user-agent';
}

const _kImageExtensions = {
  '.jpg',
  '.jpeg',
  '.png',
  '.gif',
  '.webp',
  '.avif',
  '.svg',
};

bool defaultImageRequestChecker(Uri uri) {
  final ext = urlExtension(uri.toString());

  return _kImageExtensions.contains(ext);
}

class HttpUtils {
  static bool isImageRequest(RequestOptions options) {
    return defaultImageRequestChecker(options.uri);
  }
}

extension DioResponseX<T> on Response<T> {
  int get statusCodeOrZero => statusCode != null ? statusCode! : 0;
}
