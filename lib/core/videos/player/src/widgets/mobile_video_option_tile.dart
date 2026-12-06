// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:

class MobileConfigTile extends StatelessWidget {
  const MobileConfigTile({
    required this.value,
    required this.title,
    required this.onTap,
    super.key,
  });

  final String title;
  final String value;
  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 2,
      ),
      child: ListTile(
        title: Text(title),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: TextStyle(
                color: Kurumi.themeOf(context).colorScheme.hintColor,
                fontSize: 14,
              ),
            ),
            const KurumiIcon(KurumiIcons.chevronRight),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
