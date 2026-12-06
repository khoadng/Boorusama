// Package imports:
import 'package:kurumi/material.dart';

class DestinationStack extends StatefulWidget {
  const DestinationStack({
    required this.selected,
    required this.pages,
    super.key,
  });

  final String selected;

  final Map<String, WidgetBuilder> pages;

  @override
  State<DestinationStack> createState() => _DestinationStackState();
}

class _DestinationStackState extends State<DestinationStack> {
  final _opened = <String>{};

  @override
  Widget build(BuildContext context) {
    _opened
      ..add(widget.selected)
      ..removeWhere((id) => !widget.pages.containsKey(id));

    return Stack(
      fit: StackFit.expand,
      children: [
        for (final MapEntry(key: id, value: builder) in widget.pages.entries)
          if (_opened.contains(id))
            KeyedSubtree(
              key: ValueKey(id),
              child: Visibility.maintain(
                visible: id == widget.selected,
                child: Builder(builder: builder),
              ),
            ),
      ],
    );
  }
}
