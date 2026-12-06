// Package imports:
import 'package:coreutils/coreutils.dart';

// Project imports:
import 'page_evaluation.dart';
import 'protection_detector.dart';

class ProtectionScheme {
  const ProtectionScheme({
    required this.detector,
    required this.title,
    required this.isClearanceCookie,
    this.pageEvaluator,
    this.clearanceCookieName,
  });

  final ProtectionDetector detector;
  final String title;
  final bool Function(Cookie cookie) isClearanceCookie;
  final PageEvaluator? pageEvaluator;
  final String? clearanceCookieName;

  String get protectionType => detector.protectionType;
}
