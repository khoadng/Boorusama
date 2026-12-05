// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

enum PageTurn { previous, next }

class PageTurnChip extends StatelessWidget {
  const PageTurnChip({
    required this.turn,
    required this.label,
    super.key,
    this.axis = Axis.horizontal,
    this.loading = false,
    this.onPressed,
  });

  final PageTurn turn;
  final String label;
  final Axis axis;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final icon = loading
        ? const SizedBox.square(
            dimension: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(
            switch ((turn, axis)) {
              (PageTurn.previous, Axis.horizontal) => Symbols.arrow_back,
              (PageTurn.next, Axis.horizontal) => Symbols.arrow_forward,
              (PageTurn.previous, Axis.vertical) => Symbols.arrow_upward,
              (PageTurn.next, Axis.vertical) => Symbols.arrow_downward,
            },
            color: colorScheme.onSurface,
            size: 16,
          );
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: switch (turn) {
        PageTurn.previous => [icon, const SizedBox(width: 4), Text(label)],
        PageTurn.next => [Text(label), const SizedBox(width: 4), icon],
      },
    );
    final side = BorderSide(color: colorScheme.hintColor);

    return switch (onPressed) {
      final onPressed? => KurumiMaterialActionChip(
        visualDensity: VisualDensity.compact,
        side: side,
        backgroundColor: colorScheme.surface,
        label: content,
        onPressed: onPressed,
      ),
      null => KurumiMaterialChip(
        visualDensity: VisualDensity.compact,
        side: side,
        backgroundColor: colorScheme.surface,
        label: content,
      ),
    };
  }
}
