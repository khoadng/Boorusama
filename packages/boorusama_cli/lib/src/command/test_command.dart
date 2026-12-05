import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../io/logger.dart';
import '../io/process_runner.dart';
import '../project/project.dart';
import '../testing/test_bundle.dart';
import '../testing/test_plan.dart';
import '../testing/test_report.dart';
import '../tool/tool_command.dart';
import '../tool/tool_resolver.dart';

final class TestCommand extends Command<int> {
  TestCommand() {
    _parser
      ..addFlag('help', abbr: 'h', negatable: false)
      ..addOption(
        'jobs',
        abbr: 'j',
        help: 'Number of parallel test processes.',
        defaultsTo: '${_defaultJobs()}',
      )
      ..addFlag(
        'verbose',
        abbr: 'v',
        negatable: false,
        help: 'Print the test plan and every process command.',
      );
  }

  @override
  String get name => 'test';

  @override
  String get description =>
      'Run app tests in parallel bundles. Extra arguments after -- go to '
      'flutter test.';

  @override
  String get invocation =>
      'boorusama test [options] [paths...] [-- flutter test args]';

  final _parser = ArgParser();

  static int _defaultJobs() => max(1, Platform.numberOfProcessors ~/ 2);

  @override
  Future<int> run() => runWithArguments(argResults?.arguments ?? const []);

  /// Parsed outside [CommandRunner], which would swallow the `--` separator.
  Future<int> runWithArguments(List<String> arguments) async {
    final (ownArgs, flutterArgs) = _splitArgs(arguments);
    final args = _parser.parse(ownArgs);
    if (args['help'] == true) {
      print('$description\n\nUsage: $invocation\n${_parser.usage}');
      return 0;
    }
    final verbose = args['verbose'] as bool;
    final logger = Logger(verbose: verbose);
    final jobs = int.tryParse(args['jobs'] as String) ?? _defaultJobs();
    final paths = args.rest;

    final root = Project.findRoot();
    final toolchain = await ToolResolver(
      root: root,
      env: Project.loadEnv(root),
      processRunner: ProcessRunner(logger: logger),
    ).resolve();

    final files = _discover(root, paths.isEmpty ? ['test'] : paths);
    if (files.isEmpty) {
      logger.error('No *_test.dart files found in ${paths.join(', ')}');
      return 1;
    }

    final timingsFile = File(p.join(root.path, 'build', 'test_timings.json'));
    final timings = _readTimings(timingsFile);
    final plan = TestPlan.balance(files: files, timings: timings, jobs: jobs);

    final bundleDir = Directory(p.join(root.path, 'build', 'test_bundles'));
    if (bundleDir.existsSync()) bundleDir.deleteSync(recursive: true);
    bundleDir.createSync(recursive: true);

    final report = TestReport(files: [for (final f in files) f.path]);
    final stopwatch = Stopwatch()..start();
    final progress = _Progress(report, enabled: stdout.hasTerminal);

    Future<int> launch(int i, {required Completer<void> started}) =>
        _runProcess(
          index: i,
          run: plan.runs[i],
          root: root,
          bundleDir: bundleDir,
          flutter: toolchain.flutter,
          flutterArgs: flutterArgs,
          report: report,
          logger: logger,
          onEvent: progress.update,
          started: started,
        );

    // Every `flutter test` reinstalls native assets into the shared build
    // folder as it starts, so each process waits for the previous one to
    // get past that step, which takes about a second.
    final processes = <Future<int>>[];
    for (var i = 0; i < plan.runs.length; i++) {
      final started = Completer<void>();
      final process = launch(i, started: started);
      processes.add(process);
      await Future.any([started.future, process]);
    }
    final exitCodes = await Future.wait(processes);
    stopwatch.stop();
    progress.clear();

    // A filtered run says nothing about the duration of whole files.
    if (flutterArgs.isEmpty && report.durations.isNotEmpty) {
      _writeTimings(timingsFile, {...timings, ...report.durations});
    }

    _printFailures(report);
    final seconds = (stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(1);
    final summary =
        '${report.passed} passed, ${report.failed} failed'
        '${report.skipped > 0 ? ', ${report.skipped} skipped' : ''}'
        ' in ${seconds}s (${files.length} files, ${plan.runs.length} processes)';

    final crashed = exitCodes.any((c) => c != 0);
    switch ((report.failed, crashed)) {
      case (0, false):
        logger.info(summary);
        return 0;
      case (0, true):
        logger.error('A test process exited with an error. $summary');
        return 1;
      default:
        logger.error(summary);
        return 1;
    }
  }

  Future<int> _runProcess({
    required int index,
    required TestRun run,
    required Directory root,
    required Directory bundleDir,
    required ToolCommand flutter,
    required List<String> flutterArgs,
    required TestReport report,
    required Logger logger,
    required void Function() onEvent,
    required Completer<void> started,
  }) async {
    final bundle = File(p.join(bundleDir.path, 'bundle_${index}_test.dart'))
      ..writeAsStringSync(
        bundleSource(
          files: run.files,
          bundleDir: p.relative(bundleDir.path, from: root.path),
        ),
      );

    final args = flutter.args([
      'test',
      p.relative(bundle.path, from: root.path),
      '--no-pub',
      '--reporter',
      'json',
      if (run.isSharded) ...[
        '--total-shards',
        '${run.totalShards}',
        '--shard-index',
        '${run.shardIndex}',
      ],
      ...flutterArgs,
    ]);
    logger.debug(
      'Process $index: ${run.files.length} files'
      '${run.isSharded ? ' (shard ${run.shardIndex + 1}/${run.totalShards})' : ''}',
    );

    final process = await Process.start(
      flutter.executable,
      args,
      workingDirectory: root.path,
      runInShell: Platform.isWindows,
    );
    final events = TestEventStream(report);
    final stdoutDone = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
          if (!started.isCompleted) started.complete();
          events.addLine(line);
          onEvent();
        })
        .asFuture<void>();
    final stderrDone = process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(events.unparsed.add)
        .asFuture<void>();

    final exitCode = await process.exitCode;
    await Future.wait([stdoutDone, stderrDone]);

    // Without failed tests, a non-zero exit means the bundle never ran,
    // usually because a test file does not compile.
    if (exitCode != 0 && events.failureCount == 0) {
      stderr.writeln(
        '\n── Process $index output (${run.files.join(', ')}) ──\n'
        '${events.unparsed.join('\n')}',
      );
    }
    return exitCode;
  }

  static (List<String>, List<String>) _splitArgs(List<String> rest) {
    final separator = rest.indexOf('--');
    return switch (separator) {
      -1 => (rest, const []),
      final i => (rest.sublist(0, i), rest.sublist(i + 1)),
    };
  }

  static List<TestFile> _discover(Directory root, List<String> paths) {
    final files = <String, TestFile>{};
    for (final path in paths) {
      final absolute = p.normalize(p.join(root.path, path));
      final entities = switch (FileSystemEntity.typeSync(absolute)) {
        FileSystemEntityType.directory => Directory(
          absolute,
        ).listSync(recursive: true).whereType<File>(),
        FileSystemEntityType.file => [File(absolute)],
        _ => const <File>[],
      };
      for (final file in entities) {
        if (!file.path.endsWith('_test.dart')) continue;
        final relative = p.relative(file.path, from: root.path);
        files[relative] = TestFile(
          path: relative,
          sizeInBytes: file.lengthSync(),
        );
      }
    }
    return files.values.toList()..sort((a, b) => a.path.compareTo(b.path));
  }

  static Map<String, int> _readTimings(File file) {
    if (!file.existsSync()) return const {};
    try {
      return switch (jsonDecode(file.readAsStringSync())) {
        final Map<String, dynamic> map => {
          for (final MapEntry(:key, :value) in map.entries)
            if (value case final int ms) key: ms,
        },
        _ => const {},
      };
    } on FormatException {
      return const {};
    }
  }

  static void _writeTimings(File file, Map<String, int> timings) {
    final root = file.parent.parent.path;
    final existing = {
      for (final MapEntry(:key, :value) in timings.entries)
        if (File(p.join(root, key)).existsSync()) key: value,
    };
    file
      ..createSync(recursive: true)
      ..writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert(
          Map.fromEntries(
            existing.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
          ),
        ),
      );
  }

  static void _printFailures(TestReport report) {
    for (final failure in report.failures) {
      stdout
        ..writeln()
        ..writeln('✗ ${failure.name}');
      failure.output.forEach(stdout.writeln);
      failure.errors.forEach(stdout.writeln);
    }
    if (report.failures.isNotEmpty) stdout.writeln();
  }
}

final class _Progress {
  _Progress(this._report, {required this.enabled});

  final TestReport _report;
  final bool enabled;
  var _lastDraw = DateTime.fromMillisecondsSinceEpoch(0);

  void update() {
    if (!enabled) return;
    final now = DateTime.now();
    if (now.difference(_lastDraw).inMilliseconds < 100) return;
    _lastDraw = now;
    stdout.write(
      '\r\x1B[K${_report.passed} passed, ${_report.failed} failed',
    );
  }

  void clear() {
    if (enabled) stdout.write('\r\x1B[K');
  }
}
