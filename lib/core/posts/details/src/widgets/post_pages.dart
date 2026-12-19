// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

class PostPagesCounter extends StatelessWidget {
  const PostPagesCounter({
    required this.current,
    required this.total,
    required this.axis,
    required this.onStep,
    super.key,
  });

  final int current;
  final int total;
  final Axis axis;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final colors = context.kurumiColors;

    final labels = context.t.post.detail.pages;
    final vertical = axis == Axis.vertical;
    final previous = vertical ? KurumiIcons.chevronUp : KurumiIcons.back;
    final next = vertical ? KurumiIcons.chevronDown : KurumiIcons.forward;

    Widget arrow(KurumiIconGlyph icon, String label, int delta, bool enabled) =>
        SizedBox.square(
          dimension: 40,
          child: IconButton(
            tooltip: label,
            onPressed: enabled ? () => onStep(delta) : null,
            padding: EdgeInsets.zero,
            icon: KurumiIcon(
              icon,
              size: 20,
              color: colors.onOverlay.withValues(alpha: enabled ? 1 : 0.32),
            ),
          ),
        );

    return Material(
      color: colors.overlay,
      borderRadius: KurumiBorderRadius.full,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          arrow(previous, labels.previous, -1, current > 0),
          Text(
            '${current + 1} / $total',
            style: context.kurumiText.counter.copyWith(color: colors.onOverlay),
          ),
          arrow(next, labels.next, 1, current + 1 < total),
        ],
      ),
    );
  }
}
