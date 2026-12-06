// Flutter imports:
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// Package imports:
import 'package:kurumi/kurumi.dart';

const _red = Color(0xFFFF0000);

Future<TextStyle> _pumpIcon(
  WidgetTester tester,
  KurumiIcon icon, {
  IconThemeData theme = const IconThemeData(),
}) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: IconTheme(
        data: theme,
        child: Center(child: icon),
      ),
    ),
  );
  final text = tester.widget<RichText>(find.byType(RichText));
  return text.text.style!;
}

Map<String, double> _axes(TextStyle style) => {
  for (final v in style.fontVariations ?? const <FontVariation>[])
    v.axis: v.value,
};

void main() {
  testWidgets(
    'an ambient icon theme sets the default size, color, weight and optical '
    'size',
    (tester) async {
      final style = await _pumpIcon(
        tester,
        const KurumiIcon(KurumiIcons.favorite),
        theme: const IconThemeData(
          size: 20,
          color: _red,
          weight: 200,
          opticalSize: 20,
        ),
      );

      expect(style.fontSize, 20);
      expect(style.color, _red);
      expect(_axes(style), containsPair('wght', 200.0));
      expect(_axes(style), containsPair('opsz', 20.0));
    },
  );
}
