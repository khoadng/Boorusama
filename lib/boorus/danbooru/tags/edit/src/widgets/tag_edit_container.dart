// Dart imports:
import 'dart:math';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../providers/tag_edit_notifier.dart';
import '../tag_edit_view_controller.dart';

class TagEditContainer extends ConsumerWidget {
  const TagEditContainer({
    required this.title,
    required this.maxHeight,
    required this.viewController,
    required this.child,
    super.key,
  });

  final Widget child;
  final String title;
  final double maxHeight;
  final TagEditViewController viewController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = TagEditParamsProvider.of(context);
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final viewExpanded = ref.watch(
      tagEditProvider(params).select((value) => value.viewExpanded),
    );
    final height = viewExpanded
        ? max(maxHeight - kToolbarHeight - 120.0, 280)
        : 280.0;
    final notifier = ref.watch(tagEditProvider(params).notifier);

    return Container(
      height: height.toDouble(),
      color: colorScheme.surfaceContainerLow,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            child: Row(
              children: [
                Text(
                  title,
                  style: Kurumi.themeOf(context).textTheme.titleLarge,
                ),
                const Spacer(),
                _CircularButton(
                  onTap: () {
                    final viewExpanded = notifier.toggleViewExpanded();
                    if (!viewExpanded) {
                      viewController.setMaxSplit(context);
                    } else {
                      viewController.setDefaultSplit();
                    }
                  },
                  child: !viewExpanded
                      ? const KurumiIcon(KurumiIcons.dropup)
                      : const KurumiIcon(KurumiIcons.dropdown),
                ),
                const SizedBox(width: 8),
                _CircularButton(
                  onTap: () {
                    notifier.setExpandMode(null);
                    viewController.setDefaultSplit();
                  },
                  child: const KurumiIcon(KurumiIcons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: child,
          ),
        ],
      ),
    );
  }
}

class _CircularButton extends StatelessWidget {
  const _CircularButton({
    required this.onTap,
    required this.child,
  });

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return Material(
      shape: const CircleBorder(),
      color: colorScheme.surfaceContainerHighest,
      child: Container(
        padding: const EdgeInsets.all(4),
        child: InkWell(
          radius: 32,
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: child,
        ),
      ),
    );
  }
}
