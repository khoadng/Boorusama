import 'dart:math';

final class TestFile {
  const TestFile({required this.path, required this.sizeInBytes});

  final String path;
  final int sizeInBytes;
}

/// One `flutter test` process: a bundle of test files, optionally running
/// only one shard of its tests.
final class TestRun {
  const TestRun({
    required this.files,
    this.shardIndex = 0,
    this.totalShards = 1,
  });

  final List<String> files;
  final int shardIndex;
  final int totalShards;

  bool get isSharded => totalShards > 1;
}

final class TestPlan {
  const TestPlan(this.runs);

  /// Spreads [files] over at most [jobs] processes with roughly equal
  /// expected duration. A file expected to outlast an even share is split
  /// across several processes, each running a slice of its tests.
  factory TestPlan.balance({
    required List<TestFile> files,
    required Map<String, int> timings,
    required int jobs,
  }) {
    if (files.isEmpty) return const TestPlan([]);

    final weights = estimateWeights(files: files, timings: timings);
    final total = weights.values.fold<double>(0, (a, b) => a + b);
    final target = total / max(1, jobs);

    final ordered = [...files.map((f) => f.path)]
      ..sort((a, b) => weights[b]!.compareTo(weights[a]!));

    final runs = <TestRun>[];
    var slotsLeft = max(1, jobs);
    final light = <String>[];

    for (final path in ordered) {
      final weight = weights[path]!;
      final shards = min(
        (weight / target).ceil(),
        (weight / minShardDuration.inMilliseconds).floor(),
      );
      // Keep at least one process free for the remaining files.
      final available = slotsLeft - 1;
      if (shards > 1 && available > 1) {
        final count = min(shards, available);
        for (var i = 0; i < count; i++) {
          runs.add(TestRun(files: [path], shardIndex: i, totalShards: count));
        }
        slotsLeft -= count;
      } else {
        light.add(path);
      }
    }

    final bins = List.generate(min(slotsLeft, light.length), (_) => <String>[]);
    final loads = List<double>.filled(bins.length, 0);
    for (final path in light) {
      var lightest = 0;
      for (var i = 1; i < loads.length; i++) {
        if (loads[i] < loads[lightest]) lightest = i;
      }
      bins[lightest].add(path);
      loads[lightest] += weights[path]!;
    }

    return TestPlan([
      ...runs,
      for (final bin in bins) TestRun(files: bin..sort()),
    ]);
  }

  final List<TestRun> runs;

  /// Each process pays several seconds to start and compile, so a shard
  /// shorter than this is not worth its own process.
  static const minShardDuration = Duration(seconds: 5);
}

/// Uses recorded durations where known. Unknown files are estimated from
/// their size, scaled by the duration-per-byte of the known ones.
Map<String, double> estimateWeights({
  required List<TestFile> files,
  required Map<String, int> timings,
}) {
  final known = files.where((f) => timings.containsKey(f.path)).toList();
  final knownBytes = known.fold<int>(0, (a, f) => a + f.sizeInBytes);
  final knownMs = known.fold<int>(0, (a, f) => a + timings[f.path]!);
  final msPerByte = switch ((knownBytes, knownMs)) {
    (> 0, > 0) => knownMs / knownBytes,
    _ => 1.0,
  };

  return {
    for (final f in files)
      f.path: switch (timings[f.path]) {
        final ms? => max(1, ms).toDouble(),
        null => max(1, f.sizeInBytes) * msPerByte,
      },
  };
}
