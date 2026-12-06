// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../../foundation/display.dart';
import '../../../../../../foundation/platform.dart';

class TagEditTagTile extends StatefulWidget {
  const TagEditTagTile({
    required this.onTap,
    required this.onDeleted,
    required this.title,
    super.key,
  });

  final void Function() onTap;
  final void Function() onDeleted;
  final Widget title;

  @override
  State<TagEditTagTile> createState() => _TagEditTagTileState();
}

class _TagEditTagTileState extends State<TagEditTagTile> {
  final _hover = ValueNotifier(false);

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) {
        _hover.value = true;
      },
      onExit: (_) {
        _hover.value = false;
      },
      child: InkWell(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
          ),
          child: Row(
            children: [
              Expanded(
                child: widget.title,
              ),
              ValueListenableBuilder(
                valueListenable: _hover,
                builder: (_, hover, child) => isDesktopPlatform()
                    ? hover
                          ? child!
                          : const SizedBox(
                              height: 32,
                            )
                    : child!,
                child: IconButton(
                  splashRadius: 20,
                  visualDensity: VisualDensity.compact,
                  onPressed: widget.onDeleted,
                  icon: KurumiIcon(
                    KurumiIcons.close,
                    size: kPreferredLayout.isDesktop ? 16 : 20,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
