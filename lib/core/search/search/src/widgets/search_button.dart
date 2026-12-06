// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

class SearchButton extends ConsumerWidget {
  const SearchButton({
    required this.onSearch,
    required this.allowSearch,
    super.key,
  });

  final VoidCallback onSearch;
  final bool allowSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return allowSearch
        ? FloatingActionButton(
            onPressed: onSearch,
            heroTag: null,
            child: const KurumiIcon(KurumiIcons.search),
          )
        : const SizedBox.shrink();
  }
}

class SearchButton2 extends StatelessWidget {
  const SearchButton2({
    required this.onTap,
    super.key,
  });

  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: onTap == null
            ? Kurumi.themeOf(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.1)
            : Kurumi.themeOf(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.all(4),
            child: KurumiIcon(
              KurumiIcons.search,
              color: Kurumi.themeOf(context).colorScheme.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
