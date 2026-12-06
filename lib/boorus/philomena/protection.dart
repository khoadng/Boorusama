// Package imports:
import 'package:html/parser.dart' as html;

// Project imports:
import '../../core/ddos/solver/types.dart';

final philomenaChallengeProtection = ProtectionScheme(
  detector: PhilomenaChallengeDetector(),
  title: 'Solving verification challenge',
  isClearanceCookie: (cookie) =>
      cookie.name.toLowerCase().contains('challenge'),
  pageEvaluator: evaluatePhilomenaChallengePage,
);

class PhilomenaChallengeDetector implements ProtectionDetector {
  @override
  double getProtectionConfidence(HttpResponse? response, HttpError? error) {
    final body = error?.response?.data ?? response?.data;

    return switch (body) {
      final String page when isPhilomenaChallengePage(page) => 1,
      _ => 0,
    };
  }

  @override
  double get confidenceThreshold => 1;

  @override
  String get protectionType => 'philomena_challenge';

  @override
  DetectionPhase get detectionPhase => DetectionPhase.error;
}

bool isPhilomenaChallengePage(String value) {
  if (!value.contains('/challenge')) return false;

  return html
          .parse(value)
          .querySelector('form[action="/challenge"] input[name="_key"]') !=
      null;
}

PageEvaluation evaluatePhilomenaChallengePage(String value) => switch (value) {
  _ when value.trim().isEmpty => const PageEvaluation.empty(),
  _ when isPhilomenaChallengePage(value) => const PageEvaluation.challenge(
    'form:/challenge',
  ),
  _ => const PageEvaluation.noKnownMarkers(),
};
