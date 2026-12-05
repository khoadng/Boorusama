// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';
import '../../../core/tags/metatag/widgets.dart';
import 'metatags.dart';

class SzurubooruMetatagPage extends StatefulWidget {
  const SzurubooruMetatagPage({
    required this.selected,
    required this.onSelected,
    super.key,
    this.onHelp,
  });

  final Set<String> selected;
  final ValueChanged<Metatag> onSelected;
  final VoidCallback? onHelp;

  @override
  State<SzurubooruMetatagPage> createState() => _SzurubooruMetatagPageState();
}

class _SzurubooruMetatagPageState extends State<SzurubooruMetatagPage> {
  var picker = MetatagPickerState.initial(szurubooruMetatags);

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
