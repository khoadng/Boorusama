enum MetatagComparator {
  equal('='),
  greater('>'),
  atLeast('≥'),
  less('<'),
  atMost('≤');

  const MetatagComparator(this.symbol);

  final String symbol;
}

class MetatagComparison {
  const MetatagComparison(this.tokens);

  final Map<MetatagComparator, String> tokens;

  List<MetatagComparator> get comparators => [
    MetatagComparator.equal,
    ...MetatagComparator.values.where(tokens.containsKey),
  ];

  String prefix(String name, MetatagComparator comparator) =>
      '$name${tokens[comparator] ?? ''}';
}

final _endsWithSeparator = RegExp(r'[:=<>]$');

String metatagQueryText(String value) =>
    _endsWithSeparator.hasMatch(value) ? value : '$value:';
