// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

class PostPagesCounter extends StatelessWidget {
  const PostPagesCounter({
    required this.current,
    required this.total,
    super.key,
  });

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.kurumiColors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.overlay,
        borderRadius: KurumiBorderRadius.full,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: KurumiSpacing.md,
          vertical: KurumiSpacing.xs,
        ),
        child: Text(
          '${current + 1} / $total',
          style: context.kurumiText.counter.copyWith(color: colors.onOverlay),
        ),
      ),
    );
  }
}
