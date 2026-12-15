// Package imports:
import 'package:i18n/i18n.dart';

// Project imports:
import '../../../core/search/options/types.dart';

const kHydrusSortKey = 'sort';
const kHydrusOrderKey = 'order';
const kHydrusFilesKey = 'files';

const _kDesc = 'desc';
const _kAsc = 'asc';
const _kAllMyFiles = '';

class HydrusSort {
  const HydrusSort({
    required this.type,
    required this.label,
    required this.descLabel,
    required this.ascLabel,
  });

  final int type;
  final String Function(Translations t) label;
  final String Function(Translations t) descLabel;
  final String Function(Translations t) ascLabel;
}

final kHydrusSorts = [
  HydrusSort(
    type: 2,
    label: (t) => t.hydrus.search_options.sorts.import_time,
    descLabel: (t) => t.hydrus.search_options.orders.newest_first,
    ascLabel: (t) => t.hydrus.search_options.orders.oldest_first,
  ),
  HydrusSort(
    type: 14,
    label: (t) => t.hydrus.search_options.sorts.modified_time,
    descLabel: (t) => t.hydrus.search_options.orders.newest_first,
    ascLabel: (t) => t.hydrus.search_options.orders.oldest_first,
  ),
  HydrusSort(
    type: 19,
    label: (t) => t.hydrus.search_options.sorts.archived_time,
    descLabel: (t) => t.hydrus.search_options.orders.newest_first,
    ascLabel: (t) => t.hydrus.search_options.orders.oldest_first,
  ),
  HydrusSort(
    type: 18,
    label: (t) => t.hydrus.search_options.sorts.last_viewed,
    descLabel: (t) => t.hydrus.search_options.orders.newest_first,
    ascLabel: (t) => t.hydrus.search_options.orders.oldest_first,
  ),
  HydrusSort(
    type: 0,
    label: (t) => t.hydrus.search_options.sorts.file_size,
    descLabel: (t) => t.hydrus.search_options.orders.largest_first,
    ascLabel: (t) => t.hydrus.search_options.orders.smallest_first,
  ),
  HydrusSort(
    type: 1,
    label: (t) => t.hydrus.search_options.sorts.duration,
    descLabel: (t) => t.hydrus.search_options.orders.longest_first,
    ascLabel: (t) => t.hydrus.search_options.orders.shortest_first,
  ),
  HydrusSort(
    type: 5,
    label: (t) => t.hydrus.search_options.sorts.width,
    descLabel: (t) => t.hydrus.search_options.orders.widest_first,
    ascLabel: (t) => t.hydrus.search_options.orders.slimmest_first,
  ),
  HydrusSort(
    type: 6,
    label: (t) => t.hydrus.search_options.sorts.height,
    descLabel: (t) => t.hydrus.search_options.orders.tallest_first,
    ascLabel: (t) => t.hydrus.search_options.orders.shortest_first,
  ),
  HydrusSort(
    type: 7,
    label: (t) => t.hydrus.search_options.sorts.ratio,
    descLabel: (t) => t.hydrus.search_options.orders.widest_first,
    ascLabel: (t) => t.hydrus.search_options.orders.tallest_first,
  ),
  HydrusSort(
    type: 8,
    label: (t) => t.hydrus.search_options.sorts.pixels,
    descLabel: (t) => t.hydrus.search_options.orders.most_first,
    ascLabel: (t) => t.hydrus.search_options.orders.fewest_first,
  ),
  HydrusSort(
    type: 10,
    label: (t) => t.hydrus.search_options.sorts.views,
    descLabel: (t) => t.hydrus.search_options.orders.most_first,
    ascLabel: (t) => t.hydrus.search_options.orders.fewest_first,
  ),
  HydrusSort(
    type: 11,
    label: (t) => t.hydrus.search_options.sorts.view_time,
    descLabel: (t) => t.hydrus.search_options.orders.longest_first,
    ascLabel: (t) => t.hydrus.search_options.orders.shortest_first,
  ),
];

final _kDefaultSort = kHydrusSorts.first;

class HydrusFileDomain {
  const HydrusFileDomain({
    required this.key,
    required this.name,
  });

  final String key;
  final String name;
}

typedef HydrusFileQuery = ({
  int fileSortType,
  bool fileSortAsc,
  String? fileServiceKey,
});

HydrusSort _sortOf(SearchOptionValues? values) =>
    switch (int.tryParse(values?.get(kHydrusSortKey) ?? '')) {
      final type? => kHydrusSorts.firstWhere(
        (sort) => sort.type == type,
        orElse: () => _kDefaultSort,
      ),
      null => _kDefaultSort,
    };

class HydrusFileDomainUnavailable implements Exception {
  const HydrusFileDomainUnavailable();

  @override
  String toString() =>
      'File domain unavailable. Choose another domain or reset.';
}

HydrusFileQuery hydrusFileQueryFrom(
  SearchOptionValues? values, {
  List<HydrusFileDomain> fileDomains = const [],
}) {
  final key = values?.get(kHydrusFilesKey) ?? _kAllMyFiles;
  if (key != _kAllMyFiles && !fileDomains.any((domain) => domain.key == key)) {
    // Omitting the key would silently search all local files.
    throw const HydrusFileDomainUnavailable();
  }
  return (
    fileSortType: _sortOf(values).type,
    fileSortAsc: values?.get(kHydrusOrderKey) == _kAsc,
    fileServiceKey: key == _kAllMyFiles ? null : key,
  );
}

List<SearchOptionDefinition> hydrusSearchOptionDefinitions(
  SearchOptionValues values, {
  required Translations t,
  List<HydrusFileDomain>? fileDomains,
}) {
  final sort = _sortOf(values);
  final selected = values.get(kHydrusFilesKey) ?? _kAllMyFiles;
  final domains = fileDomains ?? const <HydrusFileDomain>[];
  final unresolved =
      selected != _kAllMyFiles &&
      !domains.any((domain) => domain.key == selected);

  return [
    PickOneSearchOption(
      key: kHydrusSortKey,
      label: t.sort.sort_by,
      defaultValue: _kDefaultSort.type.toString(),
      choices: [
        for (final sort in kHydrusSorts)
          SearchOptionChoice(
            value: sort.type.toString(),
            label: sort.label(t),
          ),
      ],
    ),
    PickOneSearchOption(
      key: kHydrusOrderKey,
      label: t.hydrus.search_options.order,
      defaultValue: _kDesc,
      choices: [
        SearchOptionChoice(value: _kDesc, label: sort.descLabel(t)),
        SearchOptionChoice(value: _kAsc, label: sort.ascLabel(t)),
      ],
    ),
    if (fileDomains != null || unresolved)
      PickOneSearchOption(
        key: kHydrusFilesKey,
        label: t.hydrus.search_options.files,
        defaultValue: _kAllMyFiles,
        choices: [
          SearchOptionChoice(
            value: _kAllMyFiles,
            label: t.hydrus.search_options.all_my_files,
          ),
          if (unresolved)
            SearchOptionChoice(
              value: selected,
              label: fileDomains == null
                  ? t.hydrus.search_options.checking_domain
                  : t.hydrus.search_options.unavailable_domain,
            ),
          for (final domain in domains)
            SearchOptionChoice(value: domain.key, label: domain.name),
        ],
      ),
  ];
}
