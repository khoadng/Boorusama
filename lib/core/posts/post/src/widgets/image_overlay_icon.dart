// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

class ImageOverlayIcon extends StatelessWidget {
  const ImageOverlayIcon({
    required this.icon,
    super.key,
    this.size,
    this.color,
    this.fill,
  });

  final IconData icon;
  final double? size;
  final Color? color;
  final double? fill;

  @override
  Widget build(BuildContext context) {
    final colors = Kurumi.semanticColorsOf(context);

    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: colors.overlayDim,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: Icon(
        icon,
        color: color ?? colors.onOverlayDim,
        size: size ?? 18,
        fill: fill,
        weight: 700,
      ),
    );
  }
}
