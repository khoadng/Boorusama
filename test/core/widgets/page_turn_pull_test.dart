// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/widgets/page_turn_pull.dart';

void main() {
  final cases = [
    (extent: 390.0, trigger: 117.0, screen: 'a phone'),
    (extent: 844.0, trigger: 120.0, screen: 'a tall phone in swipe-up mode'),
    (extent: 1920.0, trigger: 120.0, screen: 'a maximized desktop window'),
  ];
  for (final c in cases) {
    test('on ${c.screen} the page turns only after ${c.trigger}px', () {
      final pull = PageTurnPull.of(c.extent);

      expect(pull.turnsOn(c.trigger - 1), isFalse);
      expect(pull.turnsOn(-c.trigger), isTrue);
    });
  }
}
