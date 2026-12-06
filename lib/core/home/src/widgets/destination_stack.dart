// Package imports:
import 'package:kurumi/material.dart';

/// Keeps every page opened so far alive and shows only [selected].
///
/// Pages are tracked by id rather than position, so adding or hiding a page
/// never hands one page's state to another. A page is built the first time
/// it is selected.
class DestinationStack extends StatefulWidget {
  const DestinationStack({
    required this.selected,
    required this.pages,
    super.key,
  });

  final String selected;

  /// Ids to page builders, in paint order.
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
