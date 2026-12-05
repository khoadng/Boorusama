// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../post/types.dart';

class PostFeedLoadStatus<T extends Post> extends StatelessWidget {
  const PostFeedLoadStatus({
    required this.feed,
    required this.currentPost,
    required this.isLast,
    required this.reachedEnd,
    super.key,
  });

  final PostFeed<T> feed;
  final ValueListenable<T> currentPost;
  final bool Function(T post) isLast;
  final bool reachedEnd;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([feed, currentPost]),
      builder: (context, _) {
        final post = currentPost.value;
        if (!isLast(post)) return const SizedBox.shrink();

        final status = switch (feed.loadState) {
          PostFeedLoadState.loading => const _Loading(),
          PostFeedLoadState.failed => _Action(
            icon: Symbols.refresh,
            label: context.t.generic.action.retry,
            onPressed: feed.retryLoadMore,
          ),
          _ when reachedEnd => Text(
            context.t.infinite_scroll.nore_more_data,
          ),
          PostFeedLoadState.exhausted => Text(
            context.t.infinite_scroll.nore_more_data,
          ),
          _ => null,
        };

        if (status == null) return const SizedBox.shrink();

        return SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 64),
              child: Material(
                color: Kurumi.themeOf(context).colorScheme.surfaceContainerHigh,
                shape: const StadiumBorder(),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: status,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox.square(
          dimension: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 10),
        Text(context.t.infinite_scroll.loading_more),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}
