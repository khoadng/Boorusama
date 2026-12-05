// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';
import '../../../core/tags/metatag/widgets.dart';
import 'metatags.dart';

class SankakuMetatagPage extends StatefulWidget {
  const SankakuMetatagPage({
    required this.selected,
    required this.onSelected,
    super.key,
    this.onHelp,
  });

  final Set<String> selected;
  final ValueChanged<Metatag> onSelected;
  final VoidCallback? onHelp;

  @override
  State<SankakuMetatagPage> createState() => _SankakuMetatagPageState();
}

class _SankakuMetatagPageState extends State<SankakuMetatagPage> {
  var picker = MetatagPickerState.initial(kSankakuMetatags);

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
