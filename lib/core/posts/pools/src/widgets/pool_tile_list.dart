// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

class PoolTileList<T> extends ConsumerWidget {
  const PoolTileList({
    required this.pools,
    required this.name,
    required this.postCount,
    required this.onTap,
    super.key,
  });

  final List<T> pools;
  final String? Function(T pool) name;
  final int? Function(T pool) postCount;
  final void Function(WidgetRef ref, T pool) onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (pools.isEmpty) {
      return const SizedBox.shrink();
    }

    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 12,
        horizontal: 8,
      ),
      child: Material(
        color: colorScheme.surfaceContainerLow,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  context.t.pool.counter(n: pools.length),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: colorScheme.outline,
                  ),
                ),
              ),
              ...pools.map(
                (pool) => ListTile(
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  dense: true,
                  minVerticalPadding: 0,
                  visualDensity: VisualDensity.compact,
                  title: Text(
                    name(pool)?.replaceAll('_', ' ') ?? '???',
                    maxLines: 2,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: switch (postCount(pool)) {
                    final count? => Text(context.t.posts.counter(n: count)),
                    _ => null,
                  },
                  trailing: const KurumiIcon(KurumiIcons.chevronRightAlt),
                  onTap: () => onTap(ref, pool),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
