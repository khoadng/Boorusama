// Dart imports:
import 'dart:async';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/material.dart';

// Project imports:
import 'package:boorusama/core/app.dart';
import 'package:boorusama/core/app_scope.dart';
import 'package:boorusama/core/bootstrap/boorusama_bootstrap.dart';
import 'package:boorusama/core/bootstrap/boorusama_runtime.dart';
import 'package:boorusama/core/bootstrap/bootstrap_host.dart';
import 'package:boorusama/core/widgets/reboot.dart';
import 'package:boorusama/foundation/boot/crash_report_writer.dart';
import 'package:boorusama/foundation/platform.dart';

import '../../support/boorusama_test_runtime.dart';

void main() {
  _testWidgetsRestoringErrorBuilder(
    'renders the app after bootstrap succeeds',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BoorusamaBootstrapHost(
            bootstrap: _ImmediateBootstrap(createTestBoorusamaRuntime()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BoorusamaCoreApp), findsOneWidget);
    },
  );

  _testWidgetsRestoringErrorBuilder(
    'renders its loading widget while bootstrap is pending',
    (
      tester,
    ) async {
      final completer = Completer<BoorusamaRuntime>();
      await tester.pumpWidget(
        MaterialApp(
          home: BoorusamaBootstrapHost(
            bootstrap: _DeferredBootstrap(completer),
            loading: const Text('Loading test'),
          ),
        ),
      );

      expect(find.text('Loading test'), findsOneWidget);
      completer.complete(createTestBoorusamaRuntime());
      await tester.pumpAndSettle();

      expect(find.byType(BoorusamaCoreApp), findsOneWidget);
    },
  );

  _testWidgetsRestoringErrorBuilder(
    'renders the crash report UI when bootstrap fails',
    (
      tester,
    ) async {
      final writer = _RecordingCrashReportWriter();
      await tester.pumpWidget(
        MaterialApp(
          home: BoorusamaBootstrapHost(
            bootstrap: _FailingBootstrap(),
            crashReportWriter: writer,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('test failure'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.download));
      await tester.pump();

      expect(writer.savedData, contains('known test log'));
    },
  );

  testWidgets(
    'restarting the app scope keeps runtime dependencies available',
    (tester) async {
      final runtime = createTestBoorusamaRuntime(
        platform: AppPlatform.android,
      );

      await tester.pumpWidget(
        BoorusamaAppScope(
          runtime: runtime,
          child: const _RestartProbe(),
        ),
      );

      expect(find.text('android'), findsOneWidget);
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(find.byType(_RestartProbe), findsNothing);
      await tester.pump();

      expect(find.text('android'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

void _testWidgetsRestoringErrorBuilder(
  String description,
  WidgetTesterCallback callback,
) {
  testWidgets(description, (tester) async {
    final originalBuilder = ErrorWidget.builder;
    try {
      await callback(tester);
    } finally {
      ErrorWidget.builder = originalBuilder;
    }
  });
}

final class _ImmediateBootstrap implements BoorusamaBootstrap {
  const _ImmediateBootstrap(this.runtime);

  final BoorusamaRuntime runtime;

  @override
  Future<BoorusamaRuntime> initialize() async => runtime;
}

final class _DeferredBootstrap implements BoorusamaBootstrap {
  const _DeferredBootstrap(this.completer);

  final Completer<BoorusamaRuntime> completer;

  @override
  Future<BoorusamaRuntime> initialize() => completer.future;
}

final class _FailingBootstrap implements BoorusamaBootstrap {
  @override
  Future<BoorusamaRuntime> initialize() {
    final failure = BoorusamaBootstrapFailure(
      error: StateError('test failure'),
      stackTrace: StackTrace.current,
      logs: 'known test log',
    );
    return Future<BoorusamaRuntime>.error(failure, failure.stackTrace);
  }
}

final class _RecordingCrashReportWriter implements CrashReportWriter {
  String? savedData;

  @override
  Future<void> save(BuildContext context, String data) {
    savedData = data;
    return Future.value();
  }
}

class _RestartProbe extends ConsumerWidget {
  const _RestartProbe();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final platform = ref.watch(appPlatformProvider);
    return MaterialApp(
      home: Column(
        children: [
          Text(platform.wireName),
          ElevatedButton(
            onPressed: () => Reboot.start(context, null),
            child: const Text('Restart'),
          ),
        ],
      ),
    );
  }
}
