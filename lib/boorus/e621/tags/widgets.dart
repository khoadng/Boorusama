// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';
import '../../../core/tags/metatag/widgets.dart';
import 'metatags.dart';

class E621MetatagPage extends StatefulWidget {
  const E621MetatagPage({
    required this.selected,
    required this.onSelected,
    super.key,
    this.onHelp,
  });

  final Set<String> selected;
  final ValueChanged<Metatag> onSelected;
  final VoidCallback? onHelp;

  @override
  State<E621MetatagPage> createState() => _E621MetatagPageState();
}

class _E621MetatagPageState extends State<E621MetatagPage> {
  var picker = MetatagPickerState.initial(e621Metatags);

  @override
  Widget build(BuildContext context) {
    return MetatagPageScaffold(
      onHelp: widget.onHelp,
      onQueryChanged: (value) =>
          setState(() => picker = picker.withQuery(value)),
      filters: MetatagFilterChips(
        picker: picker,
        onChanged: (filter) =>
            setState(() => picker = picker.withFilter(filter)),
      ),
      notice: switch (picker.filter) {
        FreeMetatags() => const MetatagFreeNotice(),
        _ => null,
      },
      body: MetatagSectionList(
        picker: picker,
        selected: widget.selected,
        onSelected: (tag) {
          Navigator.of(context).pop();
          widget.onSelected(tag);
        },
      ),
    );
  }
}
