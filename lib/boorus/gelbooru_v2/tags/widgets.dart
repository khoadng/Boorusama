// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';
import '../../../core/tags/metatag/widgets.dart';
import 'metatags.dart';

class GelbooruV2MetatagPage extends StatefulWidget {
  const GelbooruV2MetatagPage({
    required this.selected,
    required this.onSelected,
    super.key,
    this.onHelp,
  });

  final Set<String> selected;
  final ValueChanged<Metatag> onSelected;
  final VoidCallback? onHelp;

  @override
  State<GelbooruV2MetatagPage> createState() => _GelbooruV2MetatagPageState();
}

class _GelbooruV2MetatagPageState extends State<GelbooruV2MetatagPage> {
  var picker = MetatagPickerState.initial(gelbooruV2Metatags);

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
