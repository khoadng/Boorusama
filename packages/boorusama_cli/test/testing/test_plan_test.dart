import 'package:boorusama_cli/src/testing/test_plan.dart';
import 'package:test/test.dart';

TestFile _file(String path, [int size = 100]) =>
    TestFile(path: path, sizeInBytes: size);

void main() {
  group('balancing', () {
    test('splits a file that outlasts an even share across processes', () {
      final plan = TestPlan.balance(
        files: [_file('slow'), _file('a'), _file('b'), _file('c')],
        timings: {'slow': 90000, 'a': 10000, 'b': 10000, 'c': 10000},
        jobs: 4,
      );

      final slow = plan.runs.where((r) => r.files.contains('slow')).toList();
      expect(slow, hasLength(3));
      expect(slow.map((r) => r.shardIndex), [0, 1, 2]);
      expect(slow.every((r) => r.totalShards == 3), isTrue);
      expect(plan.runs, hasLength(4));
    });

    test('runs every file exactly once within the process limit', () {
      final files = [for (var i = 0; i < 20; i++) _file('f$i', 100 + i * 50)];
      final plan = TestPlan.balance(files: files, timings: const {}, jobs: 6);

      final planned = [for (final r in plan.runs) ...r.files];
      expect(plan.runs.length, lessThanOrEqualTo(6));
      expect(planned..sort(), [for (final f in files) f.path]..sort());
    });

    test('evens out the expected duration of each process', () {
      final timings = {'a': 500, 'b': 400, 'c': 300, 'd': 300, 'e': 200};
      final plan = TestPlan.balance(
        files: [for (final path in timings.keys) _file(path)],
        timings: timings,
        jobs: 2,
      );

      final loads = [
        for (final r in plan.runs) r.files.fold(0, (a, f) => a + timings[f]!),
      ];
      expect(loads..sort(), [800, 900]);
    });

    test('keeps files too short to be worth splitting in one process', () {
      final plan = TestPlan.balance(
        files: [_file('a'), _file('b')],
        timings: {'a': 3000, 'b': 3000},
        jobs: 8,
      );

      expect(plan.runs, hasLength(2));
      expect(plan.runs.any((r) => r.isSharded), isFalse);
    });
  });

  test('estimates unknown files from their size relative to known ones', () {
    final weights = estimateWeights(
      files: [_file('known', 1000), _file('new', 500)],
      timings: {'known': 4000},
    );

    expect(weights['new'], 2000);
  });
}
