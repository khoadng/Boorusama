// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:coreutils/coreutils.dart';
import 'package:dio/dio.dart';

// Project imports:
import '../../../../ddos/handler/types.dart';
import '../../../../ddos/solver/types.dart';

class DioProtectionInterceptor extends Interceptor {
  DioProtectionInterceptor({
    required HttpProtectionHandler protectionHandler,
    required Dio dio,
    bool protocolOverridden = false,
  }) : _protectionHandler = protectionHandler,
       _dio = dio,
       _protocolOverridden = protocolOverridden;

  static const _attemptKey = 'boorusama.protection_attempt';

  ProtectionAttempt _attempt(RequestOptions options) =>
      options.extra.putIfAbsent(
        _attemptKey,
        () => _protectionHandler.beginAttempt(
          options.uri,
          ProtectionSource.dio,
        ),
      ) as ProtectionAttempt;

  static const _protectionRetryKey = 'boorusama.ddos_protection_retry';
  static const _ownHeadersKey = 'boorusama.protection_own_headers';

  Map<String, String> _ownHeaders(RequestOptions options) =>
      options.extra.putIfAbsent(
        _ownHeadersKey,
        () => options.headers.map((k, v) => MapEntry(k, v.toString())),
      ) as Map<String, String>;

  final HttpProtectionHandler _protectionHandler;
  final Dio _dio;
  final bool _protocolOverridden;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final attempt = _attempt(options);
    attempt.record(
      RequestSent(
        method: options.method,
        retry: _isProtectionRetry(options),
        backend: _dio.httpClientAdapter.runtimeType.toString(),
      ),
      sensitive: ProtectionRequestDetails(options.uri),
    );
    try {
      final ownHeaders = _ownHeaders(options);
      final headers = await _protectionHandler.prepareRequestHeaders(
        options.uri,
        options.headers.map((k, v) => MapEntry(k, v.toString())),
        attempt: _attempt(options),
        ownHeaders: ownHeaders,
      );

      options.headers
        ..clear()
        ..addAll(headers);
    } catch (e) {
      attempt.record(
        ProtectionOperationFailed(
          ProtectionOperation.prepareHeaders,
          e.runtimeType.toString(),
        ),
      );
      // Continue with request even if header preparation fails
    }

    return super.onRequest(options, handler);
  }

  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    final attempt = _attempt(response.requestOptions);
    attempt.record(
      ResponseReceived(
        status: response.statusCode,
        retry: _isProtectionRetry(response.requestOptions),
      ),
    );
    _protectionHandler.observeSuccess(response.requestOptions.uri);
    if (_isProtectionRetry(response.requestOptions)) {
      return super.onResponse(response, handler);
    }

    try {
      final isProtection = await _protectionHandler.handleResponse(
        DioResponseAdapter(response),
        attempt: attempt,
        challengeUri: challengeUriFor(response.requestOptions),
      );

      if (isProtection) {
        final retryResponse = await _recoverAfterProtection(
          response.requestOptions,
        );
        _protectionHandler.resetRetryAttempts(response.requestOptions.uri);
        handler.next(retryResponse);
        return;
      }
    } catch (e) {
      attempt.record(
        ProtectionOperationFailed(
          ProtectionOperation.recoveryOrRetry,
          e.runtimeType.toString(),
        ),
      );
      // Continue with normal response if handling fails
    }

    return super.onResponse(response, handler);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = _attempt(err.requestOptions);
    attempt.record(
      ResponseReceived(
        status: err.response?.statusCode,
        errorType: err.type.name,
        retry: _isProtectionRetry(err.requestOptions),
      ),
    );
    if (_isProtectionRetry(err.requestOptions)) {
      _protectionHandler.observeRetryError(
        DioErrorAdapter(err),
        attempt: attempt,
        protocolOverridden: _protocolOverridden,
      );
      return handler.next(err);
    }

    try {
      final solved = await _protectionHandler.handleError(
        DioErrorAdapter(err),
        attempt: attempt,
        challengeUri: challengeUriFor(err.requestOptions),
      );

      if (solved) {
        final response = await _recoverAfterProtection(err.requestOptions);
        _protectionHandler.resetRetryAttempts(err.requestOptions.uri);
        handler.resolve(response);
        return;
      }
    } catch (e) {
      attempt.record(
        ProtectionOperationFailed(
          ProtectionOperation.recoveryOrRetry,
          e.runtimeType.toString(),
        ),
      );
      // If handling fails, continue with the error
    }

    return handler.next(err);
  }

  bool _isProtectionRetry(RequestOptions options) => isProtectionRetry(options);

  static bool isProtectionRetry(RequestOptions options) =>
      options.extra[_protectionRetryKey] == true;

  /// Retries with the solver's credentials. When the challenge browser loaded
  /// the requested page itself, that page answers the request if there is
  /// nothing to retry with or the retry is still blocked.
  Future<Response<dynamic>> _recoverAfterProtection(
    RequestOptions options,
  ) async {
    final attempt = _attempt(options);
    final browserPage = switch (attempt.loadedPageFor(options.uri)) {
      final html? when challengeUriFor(options) == options.uri =>
        _browserPageResponse(options, html),
      _ => null,
    };
    Response<dynamic> useBrowserPage(Response<dynamic> page) {
      attempt.record(const LoadedPageUsed());
      return page;
    }

    if (browserPage != null && !attempt.receivedCredentials) {
      return useBrowserPage(browserPage);
    }
    try {
      return await _retryAfterProtection(options);
    } on DioException {
      if (browserPage == null) rethrow;
      return useBrowserPage(browserPage);
    }
  }

  Future<Response<dynamic>> _retryAfterProtection(
    RequestOptions options,
  ) async {
    final attempt = _attempt(options);
    final previous = options.extra[_protectionRetryKey];
    options.extra[_protectionRetryKey] = true;
    var ownIdentityTried = false;

    try {
      while (true) {
        attempt.retries++;
        attempt.record(RetryDispatched(attempt.retries));
        final headers = await _protectionHandler.prepareRequestHeaders(
          options.uri,
          options.headers.map((k, v) => MapEntry(k, v.toString())),
          attempt: attempt,
          ownHeaders: _ownHeaders(options),
        );

        options.headers
          ..clear()
          ..addAll(headers);

        try {
          final response = await _dio.fetch(options);
          await _protectionHandler.confirmRetry(options.uri, attempt);
          return response;
        } on DioException catch (error) {
          if (ownIdentityTried) {
            _protectionHandler.forgetOwnIdentity(options.uri);
            rethrow;
          }
          if (attempt.retries < _protectionHandler.maxRetries &&
              _protectionHandler.selectAlternativeClearance(
                DioErrorAdapter(error),
                attempt,
              )) {
            continue;
          }
          if (!_protectionHandler.selectOwnIdentity(
            DioErrorAdapter(error),
            attempt,
          )) {
            rethrow;
          }
          ownIdentityTried = true;
        }
      }
    } finally {
      if (previous == null) {
        options.extra.remove(_protectionRetryKey);
      } else {
        options.extra[_protectionRetryKey] = previous;
      }
    }
  }
}

/// The page a challenge browser opens for [options]. Replaying a request in
/// the browser repeats its side effects, so state-changing requests open the
/// site's base page on the same origin instead.
Uri challengeUriFor(RequestOptions options) {
  final uri = options.uri;
  final replayable =
      options.method.toUpperCase() == 'GET' &&
      options.extra[stateChangingRequestKey] != true;
  if (replayable) return uri;

  final base = Uri.tryParse(options.baseUrl);
  return switch (base) {
    final base?
        when (base.isScheme('http') || base.isScheme('https')) &&
            base.origin == uri.origin =>
      base,
    _ => Uri.parse('${uri.origin}/'),
  };
}

Response<dynamic>? _browserPageResponse(RequestOptions options, String html) {
  final data = switch (options.responseType) {
    ResponseType.bytes => utf8.encode(html),
    ResponseType.stream => null,
    ResponseType.json || ResponseType.plain => html,
  };
  if (data == null) return null;
  return Response(
    requestOptions: options,
    data: data,
    statusCode: 200,
    headers: Headers.fromMap({
      Headers.contentTypeHeader: ['text/html; charset=utf-8'],
    }),
  );
}

class DioResponseAdapter implements HttpResponse {
  const DioResponseAdapter(this._response);

  final Response _response;

  @override
  int? get statusCode => _response.statusCode;
  @override
  dynamic get data => _decodeData(_response.data);
  @override
  Uri get requestUri => _response.requestOptions.uri;
  @override
  Map<String, dynamic> get headers => _response.headers.map;
}

class DioErrorAdapter implements HttpError {
  const DioErrorAdapter(this._error);
  final DioException _error;

  @override
  HttpResponse? get response =>
      _error.response != null ? DioResponseAdapter(_error.response!) : null;
  @override
  Uri get requestUri => _error.requestOptions.uri;
  @override
  String? get message => _error.message;
}

dynamic _decodeData(dynamic data) => switch (data) {
  final List<int> bytes => _tryDecodeBytes(bytes),
  _ => data,
};

dynamic _tryDecodeBytes(List<int> bytes) {
  try {
    return utf8.decode(bytes);
  } catch (_) {
    return bytes;
  }
}
