// Dart imports:
import 'dart:async';

// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:coreutils/coreutils.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/ddos/solver/src/protection_detector.dart';
import 'package:boorusama/core/ddos/solver/src/protection_diagnostics.dart';
import 'package:boorusama/core/ddos/solver/src/protection_orchestrator.dart';
import 'package:boorusama/core/ddos/solver/src/protection_solver.dart';
import 'package:boorusama/core/ddos/solver/src/types.dart';
import 'package:boorusama/core/ddos/solver/src/user_agent_provider.dart';

class FakeCookieRetriever implements CookieRetriever {
  List<Cookie> Function(String url)? onGetCookies;

  @override
  Future<List<Cookie>> getCookies(String url) async {
    return onGetCookies?.call(url) ?? [];
  }
}

class FakeCookieJar implements CookieJar {
  final saved = <Uri, List<Cookie>>{};

  @override
  final ignoreExpires = false;

  @override
  Future<void> saveFromResponse(Uri uri, List<Cookie> cookies) async {
    saved[uri] = cookies;
  }

  @override
  Future<List<Cookie>> loadForRequest(Uri uri) async {
    return saved[uri] ?? [];
  }

  @override
  Future<void> delete(Uri uri, [bool withDomainSharedCookie = false]) async {
    saved.remove(uri);
  }

  @override
  Future<void> deleteAll() async {
    saved.clear();
  }
}

class FakeProtectionSolver implements ProtectionSolver {
  var solveResult = true;
  var solveCallCount = 0;

  @override
  String get protectionType => 'cloudflare';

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
    solveCallCount++;
    return solveResult;
  }

  @override
  Future<void> cancel() async {}
}

class FakeUserAgentProvider implements UserAgentProvider {
  @override
  Future<String?> getUserAgent() async => 'TestAgent/1.0';
}

class FakeHttpResponse implements HttpResponse {
  FakeHttpResponse({this.statusCode, this.data, Uri? requestUri})
    : requestUri = requestUri ?? Uri.parse('https://example.com');

  @override
  final int? statusCode;
  @override
  final dynamic data;
  @override
  final Uri requestUri;
  @override
  Map<String, dynamic> get headers => {};
}

class FakeHttpError implements HttpError {
  FakeHttpError({this.response, this.message, Uri? requestUri})
    : requestUri = requestUri ?? Uri.parse('https://example.com');

  @override
  final HttpResponse? response;
  @override
  final Uri requestUri;
  @override
  final String? message;
}

void main() {
  group('solver metadata', () {
    late LazyAsync<CookieJar> cookieJar;

    setUp(() {
      cookieJar = LazyAsync(() async => FakeCookieJar());
    });

    test('does not initialize platform webviews', () async {
      final solvers = <ProtectionSolver>[
        CloudflareSolver(contextProvider: () => null, cookieJar: cookieJar),
        AftSolver(contextProvider: () => null, cookieJar: cookieJar),
        CaptchaAccessDeniedSolver(
          contextProvider: () => null,
          cookieJar: cookieJar,
        ),
      ];

      expect(
        solvers.map((solver) => solver.protectionType),
        ['cloudflare', 'aft', 'captcha_access_denied'],
      );
      expect(solvers.every((solver) => !solver.isSolving), isTrue);

      for (final solver in solvers) {
        await solver.cancel();
      }
    });
  });

  group('ProtectionOrchestrator', () {
    late FakeProtectionSolver fakeSolver;
    late FakeUserAgentProvider fakeUaProvider;

    setUp(() {
      fakeSolver = FakeProtectionSolver();
      fakeUaProvider = FakeUserAgentProvider();
    });

    test('returns false when no detector matches', () async {
      final orchestrator = ProtectionOrchestrator(
        detectors: [CloudflareDetector()],
        solvers: [fakeSolver],
        userAgentProvider: fakeUaProvider,
      );

      final error = FakeHttpError(
        response: FakeHttpResponse(statusCode: 200, data: 'OK'),
      );

      final result = await orchestrator.handleError(
        _FakeBuildContext(),
        error,
      );
      expect(result, false);
      expect(fakeSolver.solveCallCount, 0);
    });

    test('returns false when no solver matches detector type', () async {
      final orchestrator = ProtectionOrchestrator(
        detectors: [CloudflareDetector()],
        solvers: [],
        userAgentProvider: fakeUaProvider,
      );

      final error = FakeHttpError(
        response: FakeHttpResponse(
          statusCode: 403,
          data: 'cloudflare cf_chl challenge',
        ),
      );

      final result = await orchestrator.handleError(
        _FakeBuildContext(),
        error,
      );
      expect(result, false);
    });

    test('deduplicates concurrent requests for the same URI', () async {
      final solveCompleter = Completer<bool>();
      final slowSolver = _SlowSolver(completer: solveCompleter);

      final orchestrator = ProtectionOrchestrator(
        detectors: [CloudflareDetector()],
        solvers: [slowSolver],
        userAgentProvider: fakeUaProvider,
      );

      final error = FakeHttpError(
        response: FakeHttpResponse(
          statusCode: 403,
          data: 'cloudflare cf_chl challenge',
        ),
      );

      final records = <ProtectionRecord>[];
      final firstAttempt = ProtectionAttempt(
        source: ProtectionSource.dio,
        host: error.requestUri.host,
        onEvent: (record, {sensitive}) => records.add(record),
      );
      final secondAttempt = ProtectionAttempt(
        source: ProtectionSource.dio,
        host: error.requestUri.host,
        onEvent: (record, {sensitive}) => records.add(record),
      );
      final first = orchestrator.handleError(
        _FakeBuildContext(),
        error,
        attempt: firstAttempt,
      );
      final second = orchestrator.handleError(
        _FakeBuildContext(),
        error,
        attempt: secondAttempt,
      );
      expect(firstAttempt.id, isNot(secondAttempt.id));
      expect(secondAttempt.session, same(firstAttempt.session));
      final attachments = records
          .map((record) => record.event)
          .whereType<SolverAttached>()
          .toList();
      expect(attachments.map((event) => event.joined), [false, true]);
      expect(attachments.map((event) => event.solverId).toSet(), {
        firstAttempt.session!.id,
      });
      expect(
        records.map((record) => record.event).whereType<DetectorEvaluated>(),
        hasLength(2),
      );

      solveCompleter.complete(true);

      expect(await first, true);
      expect(await second, true);
      expect(slowSolver.solveCallCount, 1);
    });

    test('only uses response-phase detectors for handleResponse', () async {
      final orchestrator = ProtectionOrchestrator(
        detectors: [CloudflareDetector()],
        solvers: [fakeSolver],
        userAgentProvider: fakeUaProvider,
      );

      final response = FakeHttpResponse(
        statusCode: 403,
        data: 'cloudflare cf_chl challenge',
      );

      final result = await orchestrator.handleResponse(response);
      expect(result, false);
      expect(fakeSolver.solveCallCount, 0);
    });

    test('handles solver exception gracefully', () async {
      final orchestrator = ProtectionOrchestrator(
        detectors: [CloudflareDetector()],
        solvers: [_ThrowingSolver()],
        userAgentProvider: fakeUaProvider,
      );

      final error = FakeHttpError(
        response: FakeHttpResponse(
          statusCode: 403,
          data: 'cloudflare cf_chl challenge',
        ),
      );

      final result = await orchestrator.handleError(
        _FakeBuildContext(),
        error,
      );
      expect(result, false);
    });
  });
}

class _SlowSolver implements ProtectionSolver {
  _SlowSolver({required this.completer});

  final Completer<bool> completer;
  var solveCallCount = 0;

  @override
  String get protectionType => 'cloudflare';
  @override
  bool get isSolving => false;
  @override
  bool isClearanceCookie(Cookie cookie) => false;

  @override
  Future<bool> solve({
    required Uri uri,
    String? userAgent,
    ProtectionSession? diagnostics,
  }) {
    solveCallCount++;
    return completer.future;
  }

  @override
  Future<void> cancel() async {}
}

class _ThrowingSolver implements ProtectionSolver {
  @override
  String get protectionType => 'cloudflare';
  @override
  bool get isSolving => false;
  @override
  bool isClearanceCookie(Cookie cookie) => false;

  @override
  Future<bool> solve({
    required Uri uri,
    String? userAgent,
    ProtectionSession? diagnostics,
  }) {
    throw Exception('Solver crashed');
  }

  @override
  Future<void> cancel() async {}
}

class _FakeBuildContext extends Fake implements BuildContext {}
