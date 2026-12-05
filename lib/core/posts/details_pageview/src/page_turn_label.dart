// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

class PageTurnLabel extends StatelessWidget {
  const PageTurnLabel({
    required this.label,
    super.key,
    this.caption,
    this.captions = const [],
    this.alignment = CrossAxisAlignment.center,
    this.dense = false,
  });

  final String label;
  final String? caption;

  // Every caption this label can switch between. They are all laid out so the
  // pill keeps one width while the caption changes.
  final List<String> captions;
  final CrossAxisAlignment alignment;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final extended = context.extendedColorScheme;
    final textAlign = switch (alignment) {
      CrossAxisAlignment.start => TextAlign.start,
      CrossAxisAlignment.end => TextAlign.end,
      _ => TextAlign.center,
    };
    final captionStyle = TextStyle(
      color: extended.onSurfaceContainerOverlay.withValues(alpha: 0.85),
      fontSize: dense ? 11 : 12,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: extended.surfaceContainerOverlay,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: dense
            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
            : const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: alignment,
          children: [
            Text(
              label,
              style: TextStyle(
                color: extended.onSurfaceContainerOverlay,
                fontSize: dense ? 13 : 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (caption case final caption?) ...[
              const SizedBox(height: 2),
              Stack(
                alignment: switch (alignment) {
                  CrossAxisAlignment.start => AlignmentDirectional.centerStart,
                  CrossAxisAlignment.end => AlignmentDirectional.centerEnd,
                  _ => AlignmentDirectional.center,
                },
                children: [
                  for (final text in {...captions, caption})
                    Visibility(
                      visible: text == caption,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: Text(
                        text,
                        textAlign: textAlign,
                        style: captionStyle,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
