// Dart imports:
import 'dart:typed_data';

// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:booru_clients/philomena.dart';
import 'package:coreutils/coreutils.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/boorus/philomena/protection.dart';
import 'package:boorusama/core/ddos/handler/types.dart';
import 'package:boorusama/core/ddos/solver/types.dart';
import 'package:boorusama/core/http/client/src/interceptors/dio_protection_interceptor.dart';

import '../../ddos/protection_detector_test.dart'
    show FakeHttpError, FakeHttpResponse;
import '../../ddos/protection_solver_test.dart'
    show FakeCookieJar, FakeUserAgentProvider;

const _challengePage = '''
<html>
  <head><title>Attention Required! - Derpibooru</title></head>
  <body>
    <p>Please confirm you are not a robot.</p>
    <form class="derpi-challenge" action="/challenge" method="post">
      <input type="hidden" name="referer" value="/api/v1/json/search/images?q=score.gte:100&amp;per_page=60" />
      <input type="hidden" name="_key" value="1796523813.dda8e95f" />
      <input class="derpi-challenge" type="submit" value="I'm not a robot!" />
    </form>
  </body>
</html>
''';

void main() {
  final detectionCases = [
    (
      name: '501 challenge form',
      statusCode: 501,
      body: _challengePage,
      shouldDetect: true,
    ),
    (
      name: 'challenge form under another status',
      statusCode: 403,
      body: _challengePage,
      shouldDetect: true,
    ),
    (
      name: 'page that only links to the challenge path',
      statusCode: 501,
      body: '<html><a href="/challenge">help</a></html>',
      shouldDetect: false,
    ),
    (
      name: 'plain 501 error',
      statusCode: 501,
      body: '<html>Not Implemented</html>',
      shouldDetect: false,
    ),
  ];
  for (final c in detectionCases) {
    test('${c.shouldDetect ? "detects" : "ignores"} ${c.name}', () {
      final detector = philomenaChallengeProtection.detector;
      final error = FakeHttpError(
        response: FakeHttpResponse(statusCode: c.statusCode, data: c.body),
      );
      final confidence = detector.getProtectionConfidence(null, error);
      expect(confidence >= detector.confidenceThreshold, c.shouldDetect);
    });
  }

  final pageCases = [
    (
      name: 'challenge form',
      page: _challengePage,
      reason: PageDecisionReason.challengeMarker,
    ),
    (
      name: 'cleared JSON response',
      page: '<html><body><pre>{"images":[]}</pre></body></html>',
      reason: PageDecisionReason.noKnownMarkers,
    ),
    (name: 'blank page', page: ' ', reason: PageDecisionReason.emptyDocument),
  ];
  for (final c in pageCases) {
    test('challenge browser judges ${c.name} as ${c.reason.name}', () {
      expect(
        philomenaChallengeProtection.pageEvaluator!(c.page).reason,
        c.reason,
      );
    });
  }

  test(
    'a challenged search opens the solver and returns the retried result',
    () async {
      final solver = _Solver();
      final handler = HttpProtectionHandler(
        orchestrator: ProtectionOrchestrator(
          detectors: [
            CloudflareDetector(),
            AftDetector(),
            CaptchaAccessDeniedDetector(),
            philomenaChallengeProtection.detector,
          ],
          solvers: [solver],
          userAgentProvider: FakeUserAgentProvider(),
        ),
        cookieJar: LazyAsync(() async => FakeCookieJar()),
        contextProvider: () => _Context(),
      );
      final adapter = _Adapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://derpibooru.org'))
        ..httpClientAdapter = adapter;
      addTearDown(dio.close);
      dio.interceptors.addAll([
        PhilomenaRateLimitInterceptor(
          ignoresBackoff: DioProtectionInterceptor.isProtectionRetry,
        ),
        DioProtectionInterceptor(protectionHandler: handler, dio: dio),
      ]);

      final response = await dio.get<dynamic>(
        '/api/v1/json/search/images',
        queryParameters: {'q': 'score.gte:100', 'per_page': 60},
      );

      expect(solver.calls, 1);
      expect(adapter.requests, 2);
      expect(response.statusCode, 200);
      expect(response.data, contains('images'));
    },
  );
}

class _Solver implements ProtectionSolver {
  var calls = 0;
  @override
  String get protectionType => philomenaChallengeProtection.protectionType;
  @override
  bool get isSolving => false;
  @override
  bool isClearanceCookie(Cookie cookie) => false;
  @override
  Future<bool> solve({
    required Uri uri,
    String? userAgent,
    ProtectionSession? diagnostics,
  }) async {
    calls++;
    return true;
  }

  @override
  Future<void> cancel() async {}
}

class _Context extends Fake implements BuildContext {}

class _Adapter implements HttpClientAdapter {
  var requests = 0;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests++;
    return requests == 1
        ? ResponseBody.fromString(
            _challengePage,
            501,
            headers: {
              Headers.contentTypeHeader: ['text/html'],
            },
          )
        : ResponseBody.fromString(
            '{"images":[],"total":0}',
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
  }

  @override
  void close({bool force = false}) {}
}
