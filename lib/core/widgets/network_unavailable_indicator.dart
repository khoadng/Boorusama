// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

class NetworkUnavailableIndicator extends StatelessWidget {
  const NetworkUnavailableIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final message = context.t.network.unavailable;

    return Semantics(
      label: message,
      liveRegion: true,
      excludeSemantics: true,
      child: Material(
        color: colorScheme.surface,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 8,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                KurumiIcon(
                  KurumiIcons.offline,
                  size: 16,
                  color: colorScheme.onSurface,
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
