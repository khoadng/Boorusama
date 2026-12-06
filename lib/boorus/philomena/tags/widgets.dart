// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import '../../../core/tags/metatag/types.dart';
import '../../../core/tags/metatag/widgets.dart';
import 'metatags.dart';

class PhilomenaMetatagPage extends StatefulWidget {
  const PhilomenaMetatagPage({
    required this.selected,
    required this.onSelected,
    super.key,
    this.onHelp,
    this.onComparisonSelected,
  });

  final Set<String> selected;
  final ValueChanged<Metatag> onSelected;
  final VoidCallback? onHelp;
  final ValueChanged<String>? onComparisonSelected;

  @override
  State<PhilomenaMetatagPage> createState() => _PhilomenaMetatagPageState();
}

class _PhilomenaMetatagPageState extends State<PhilomenaMetatagPage> {
  var picker = MetatagPickerState.initial(philomenaMetatags);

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
        comparison: philomenaComparison,
        onComparisonSelected: switch (widget.onComparisonSelected) {
          final onSelected? => (prefix) {
            Navigator.of(context).pop();
            onSelected(prefix);
          },
          null => null,
        },
      ),
    );
  }
}
