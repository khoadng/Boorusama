import 'dart:convert';

import 'package:boorusama_cli/src/testing/test_report.dart';
import 'package:test/test.dart';

String _start(int id, String name, int time) => jsonEncode({
  'type': 'testStart',
  'test': {'id': id, 'name': name},
  'time': time,
});

String _done(int id, int time, {String result = 'success'}) => jsonEncode({
  'type': 'testDone',
  'testID': id,
  'result': result,
  'hidden': false,
  'skipped': false,
  'time': time,
});

String _error(int id, String message) => jsonEncode({
  'type': 'error',
  'testID': id,
  'error': message,
  'stackTrace': '',
});

void main() {
  test('adds test durations to the file each test was bundled from', () {
    final report = TestReport(files: ['test/a_test.dart', 'test/b_test.dart']);
    TestEventStream(report)
      ..addLine(_start(1, 'test/a_test.dart first', 0))
      ..addLine(_done(1, 30))
      ..addLine(_start(2, 'test/a_test.dart second', 30))
      ..addLine(_done(2, 50))
      ..addLine(_start(3, 'test/b_test.dart only', 50))
      ..addLine(_done(3, 60));

    expect(report.durations, {'test/a_test.dart': 50, 'test/b_test.dart': 10});
    expect(report.passed, 3);
  });

  test('an error after a test passed turns it into a failure', () {
    final report = TestReport(files: const []);
    TestEventStream(report)
      ..addLine(_start(1, 'leaks async work', 0))
      ..addLine(_done(1, 10))
      ..addLine(_error(1, 'Bad state: disposed'));

    expect(report.passed, 0);
    expect(report.failures.single.name, 'leaks async work');
    expect(report.failures.single.errors.single, 'Bad state: disposed');
  });

  test('a failing test with several errors is reported once', () {
    final report = TestReport(files: const []);
    TestEventStream(report)
      ..addLine(_start(1, 'breaks', 0))
      ..addLine(_error(1, 'first'))
      ..addLine(_error(1, 'second'))
      ..addLine(_done(1, 10, result: 'error'));

    expect(report.failed, 1);
    expect(report.failures.single.errors, ['first', 'second']);
  });

  test('keeps lines that are not test events as process output', () {
    final report = TestReport(files: const []);
    final stream = TestEventStream(report)
      ..addLine('lib/broken.dart:1:1: Error: Expected a declaration')
      ..addLine('');

    expect(stream.unparsed, [
      'lib/broken.dart:1:1: Error: Expected a declaration',
    ]);
  });
}
