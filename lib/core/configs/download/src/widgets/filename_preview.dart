// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:

class FilenamePreview extends StatelessWidget {
  const FilenamePreview({
    required this.filename,
    super.key,
    this.padding,
  });

  final String filename;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          KurumiIcon(
            KurumiIcons.filenameFormat,
            size: 16,
            color: Kurumi.themeOf(context).colorScheme.primary,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              filename,
              style: Kurumi.themeOf(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Kurumi.themeOf(context).colorScheme.hintColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
