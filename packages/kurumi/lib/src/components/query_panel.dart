import 'package:material_ui/material_ui.dart';

/// A raised panel under the search field that helps build one query value.
class KurumiQueryPanel extends StatelessWidget {
  const KurumiQueryPanel({
    required this.child,
    super.key,
    this.header,
    this.margin = const EdgeInsets.fromLTRB(12, 4, 12, 0),
    this.padding = const EdgeInsets.all(14),
  });

  final Widget? header;
  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header case final header?) ...[
                SizedBox(height: 30, child: header),
                const SizedBox(height: 14),
              ],
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// The metatag name at the start of a [KurumiQueryPanel] header.
class KurumiQueryName extends StatelessWidget {
  const KurumiQueryName(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Text(
      name,
      style: TextStyle(
        fontFamily: 'monospace',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Color.lerp(colorScheme.primary, colorScheme.onSurface, 0.55),
      ),
    );
  }
}

/// A row with [KurumiQueryName] and a short line of text, for panels whose
/// body has no header of its own.
class KurumiQueryHeader extends StatelessWidget {
  const KurumiQueryHeader({
    required this.name,
    super.key,
    this.text,
  });

  final String name;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        KurumiQueryName(name),
        if (text case final text?) ...[
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
