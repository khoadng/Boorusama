import 'dart:convert';

final class TestFailure {
  TestFailure({required this.name, required this.output});

  final String name;
  final List<String> output;
  final errors = <String>[];
}

/// Collects results from the `--reporter json` event stream of one or more
/// `flutter test` processes.
final class TestReport {
  TestReport({required this.files});

  /// Bundled tests are named after their file, which maps durations back to
  /// files.
  final List<String> files;

  var passed = 0;
  var skipped = 0;
  final failures = <TestFailure>[];
  final durations = <String, int>{};

  int get failed => failures.length;

  void _recordDuration(String name, int ms) {
    for (final file in files) {
      if (name.startsWith('$file ')) {
        durations.update(file, (v) => v + ms, ifAbsent: () => ms);
        return;
      }
    }
  }
}

final class _TestState {
  _TestState({required this.name, required this.start});

  final String name;
  final int start;
  final output = <String>[];
  TestFailure? failure;
  var countedAsPassed = false;
}

/// Parses one process's output. Test IDs are only unique per process.
final class TestEventStream {
  TestEventStream(this._report);

  final TestReport _report;
  final _tests = <int, _TestState>{};
  final unparsed = <String>[];
  var failureCount = 0;

  void addLine(String line) {
    final event = _decode(line);
    if (event == null) {
      if (line.trim().isNotEmpty) unparsed.add(line);
      return;
    }

    switch (event) {
      case {
        'type': 'testStart',
        'test': {'id': final int id, 'name': final String name},
        'time': final int time,
      }:
        _tests[id] = _TestState(name: name, start: time);
      case {'type': 'print', 'testID': final int id, 'message': final String m}:
        _tests[id]?.output.add(m);
      case {
        'type': 'error',
        'testID': final int id,
        'error': final String error,
      }:
        final test = _tests[id];
        if (test == null) return;
        _failureOf(test).errors.add(
          [error, event['stackTrace'] ?? ''].join('\n').trimRight(),
        );
      case {
        'type': 'testDone',
        'testID': final int id,
        'result': final String result,
        'hidden': final bool hidden,
        'time': final int time,
      }:
        final test = _tests[id];
        if (test == null) return;
        _report._recordDuration(test.name, time - test.start);
        if (result != 'success') {
          _failureOf(test);
        } else if (test.failure == null && !hidden) {
          if (event['skipped'] == true) {
            _report.skipped++;
          } else {
            _report.passed++;
            test.countedAsPassed = true;
          }
        }
    }
  }

  TestFailure _failureOf(_TestState test) {
    if (test.failure case final failure?) return failure;
    // Errors can arrive after a test already passed.
    if (test.countedAsPassed) {
      _report.passed--;
      test.countedAsPassed = false;
    }
    final failure = TestFailure(name: test.name, output: test.output);
    test.failure = failure;
    _report.failures.add(failure);
    failureCount++;
    return failure;
  }

  static Map<String, dynamic>? _decode(String line) {
    if (!line.startsWith('{')) return null;
    try {
      return switch (jsonDecode(line)) {
        final Map<String, dynamic> map => map,
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }
}
