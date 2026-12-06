// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

class PlayPauseButton extends StatelessWidget {
  const PlayPauseButton({
    required this.isPlaying,
    required this.onPlayingChanged,
    super.key,
    this.padding,
    this.semanticLabel,
  });

  final ValueNotifier<bool> isPlaying;
  final void Function(bool value) onPlayingChanged;
  final EdgeInsetsGeometry? padding;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: isPlaying,
      builder: (_, playing, _) => Semantics(
        button: true,
        enabled: true,
        label: semanticLabel,
        onTap: () => onPlayingChanged(playing),
        child: KurumiCircularIconButton(
          constraints: const BoxConstraints(),
          padding: padding ?? EdgeInsets.zero,
          backgroundColor: Colors.transparent,
          semanticLabel: semanticLabel,
          onPressed: () => onPlayingChanged(playing),
          icon: KurumiIcon(
            playing ? KurumiIcons.pause : KurumiIcons.play,
            filled: true,
          ),
        ),
      ),
    );
  }
}
