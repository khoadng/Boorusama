import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boorusama/core/http/client/providers.dart';

/// Returns the same small PNG for every requested image URL in widget tests,
/// adding each requested URL to [requests] when given.
Override deterministicImageDioOverride({List<String>? requests}) =>
    dioForWidgetProvider.overrideWith(
      (ref, _) => _fixedImageDio(ref, requests: requests),
    );

/// Serves site favicons, which otherwise reach the network, as a small PNG.
Override deterministicFaviconDioOverride() =>
    faviconDioProvider.overrideWith(_fixedImageDio);

Dio _fixedImageDio(Ref ref, {List<String>? requests}) {
  final dio = Dio()..httpClientAdapter = _FixedImageAdapter(requests);
  ref.onDispose(dio.close);
  return dio;
}

final class _FixedImageAdapter implements HttpClientAdapter {
  _FixedImageAdapter([this.requests]);

  final List<String>? requests;

  static final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR4nGNgYAAAAAMAAbitOmMAAAAASUVORK5CYII=',
  );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests?.add(options.uri.toString());
    return ResponseBody.fromBytes(
      _png,
      200,
      headers: const {
        Headers.contentTypeHeader: ['image/png'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
