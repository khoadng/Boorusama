import 'package:kurumi/kurumi.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'date_syntax.dart';

void main() => runApp(const PlaygroundApp());

class PlaygroundApp extends StatefulWidget {
  const PlaygroundApp({super.key});

  @override
  State<PlaygroundApp> createState() => _PlaygroundAppState();
}

class _PlaygroundAppState extends State<PlaygroundApp> {
  var _mode = KurumiThemeMode.amoledDark;
  var _locale = _locales.firstWhere(
    (l) => l.toString() == const String.fromEnvironment('LOCALE'),
    orElse: () => _locales.first,
  );

  static const _locales = [
    Locale('en', 'US'),
    Locale('en', 'GB'),
    Locale('de'),
    Locale('ja'),
  ];

  static const _modes = [
    KurumiThemeMode.amoledDark,
    KurumiThemeMode.dark,
    KurumiThemeMode.light,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeFrom(
      _mode,
      colorScheme: switch (_mode) {
        KurumiThemeMode.light => KurumiColorSchemes.light,
        KurumiThemeMode.amoledDark => KurumiColorSchemes.amoledDark,
        _ => KurumiColorSchemes.dark,
      },
      systemDarkMode: true,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: _locale,
      supportedLocales: _locales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, navigator) => KurumiTheme(
        data: KurumiThemeData.fromMaterial(theme),
        child: navigator!,
      ),
      home: DatePlayground(
        onCycleTheme: () => setState(
          () => _mode = _modes[(_modes.indexOf(_mode) + 1) % _modes.length],
        ),
        onCycleLocale: () => setState(
          () => _locale =
              _locales[(_locales.indexOf(_locale) + 1) % _locales.length],
        ),
      ),
    );
  }
}

class DatePlayground extends StatefulWidget {
  const DatePlayground({
    required this.onCycleTheme,
    required this.onCycleLocale,
    super.key,
  });

  final VoidCallback onCycleTheme;
  final VoidCallback onCycleLocale;

  @override
  State<DatePlayground> createState() => _DatePlaygroundState();
}

class _DatePlaygroundState extends State<DatePlayground> {
  final _text = _MetatagController(
    text: const String.fromEnvironment('TEXT', defaultValue: 'age:'),
  );
  final _chips = <String>[];

  static const _presets = [
    KurumiRelativeTimePreset(
      label: 'Last 24 hours',
      value: KurumiRelativeTime(
        KurumiRelativeTimeDirection.newer,
        1,
        KurumiTimeUnit.day,
      ),
      caption: 'age:<1d',
    ),
    KurumiRelativeTimePreset(
      label: 'Last week',
      value: KurumiRelativeTime(
        KurumiRelativeTimeDirection.newer,
        1,
        KurumiTimeUnit.week,
      ),
      caption: 'age:<1w',
    ),
    KurumiRelativeTimePreset(
      label: 'Last month',
      value: KurumiRelativeTime(
        KurumiRelativeTimeDirection.newer,
        1,
        KurumiTimeUnit.month,
      ),
      caption: 'age:<1mo',
    ),
    KurumiRelativeTimePreset(
      label: 'Last year',
      value: KurumiRelativeTime(
        KurumiRelativeTimeDirection.newer,
        1,
        KurumiTimeUnit.year,
      ),
      caption: 'age:<1y',
    ),
    KurumiRelativeTimePreset(
      label: 'Older than a year',
      value: KurumiRelativeTime(
        KurumiRelativeTimeDirection.older,
        1,
        KurumiTimeUnit.year,
      ),
      caption: 'age:>1y',
    ),
  ];

  static const _samples = [
    'age:',
    'age:<3d',
    'age:>2y',
    'date:',
    'date:2024-05-10..2024-05-24',
    'date:2023-11-01..2024-02-29',
    'date:2019-01-01..2021-12-31',
    'date:>2020-12-31',
    'date:<2024-05-10',
  ];

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _setText(String value) => _text.value = TextEditingValue(
    text: value,
    selection: TextSelection.collapsed(offset: value.length),
  );

  void _commit(String query) => setState(() {
    _chips.add(query);
    _setText('');
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: KurumiSearchBar(
            controller: _text,
            autofocus: true,
            hintText: 'Search...',
            leading: IconButton(
              onPressed: () {},
              icon: const Icon(Symbols.arrow_back),
            ),
            trailing: _text.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Symbols.close),
                    onPressed: _text.clear,
                  ),
            onSubmitted: (value) =>
                value.trim().isEmpty ? null : _commit(value.trim()),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                KurumiPopupMenuButton(
                  maxWidth: 280,
                  items: [
                    for (final sample in _samples)
                      KurumiPopupMenuItem(
                        title: Text(sample),
                        icon: const Icon(Symbols.edit),
                        onTap: () => _setText(sample),
                      ),
                    KurumiPopupMenuItem(
                      title: Text(
                        'Language: ${Localizations.localeOf(context)}',
                      ),
                      icon: const Icon(Symbols.translate),
                      onTap: widget.onCycleLocale,
                    ),
                    KurumiPopupMenuItem(
                      title: const Text('Switch theme'),
                      icon: const Icon(Symbols.palette),
                      onTap: widget.onCycleTheme,
                    ),
                  ],
                ),
                Expanded(
                  child: SizedBox(
                    height: 35,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final (i, chip) in _chips.indexed)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: _SelectedChip(
                              query: chip,
                              onDeleted: () =>
                                  setState(() => _chips.removeAt(i)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: 9, color: colorScheme.outlineVariant),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 4, bottom: 16),
                children: [?_panel()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget? _panel() => switch (DateInput.parse(_text.text)) {
    AgeInput(:final raw, :final age) when raw.isEmpty || age != null =>
      KurumiQueryPanel(
        header: const KurumiQueryHeader(name: 'age', text: 'how long ago?'),
        child: KurumiRelativeTimePicker(
          value: age,
          presets: _presets,
          onChanged: (a) => _setText('age:${formatAge(a)}'),
          onAdd: (a) => _commit('age:${formatAge(a)}'),
          onPresetSelected: (a) => _commit('age:${formatAge(a)}'),
          onPickDates: () => _setText('date:'),
        ),
      ),
    DateValueInput(:final raw, :final query)
        when raw.isEmpty || query != null =>
      KurumiQueryPanel(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
        child: KurumiDateQueryPicker(
          value: query,
          leading: const KurumiQueryName('date'),
          onChanged: (q) => _setText('date:${formatDateValue(q)}'),
          onAdd: (q) => _commit('date:${formatDateValue(q)}'),
        ),
      ),
    _ => null,
  };
}

class _SelectedChip extends StatelessWidget {
  const _SelectedChip({required this.query, required this.onDeleted});

  final String query;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final meta = colorScheme.brightness == Brightness.dark
        ? const Color.fromARGB(255, 217, 187, 98)
        : const Color.fromARGB(255, 253, 146, 0);
    final (name, value) = switch (query.indexOf(':')) {
      final i when i > 0 => (query.substring(0, i), query.substring(i + 1)),
      _ => (null, query),
    };

    return Chip(
      visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      side: BorderSide.none,
      backgroundColor: colorScheme.secondaryContainer,
      deleteIcon: Icon(
        Symbols.close,
        color: colorScheme.error,
        size: 18,
        weight: 600,
      ),
      onDeleted: onDeleted,
      labelPadding: const EdgeInsets.symmetric(horizontal: 2),
      label: Text.rich(
        TextSpan(
          style: const TextStyle(fontWeight: FontWeight.w500),
          children: [
            if (name != null)
              TextSpan(
                text: '$name: ',
                style: TextStyle(
                  color: meta,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  fontSize: 15,
                ),
              ),
            TextSpan(
              text: value,
              style: TextStyle(color: colorScheme.onSecondaryContainer),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetatagController extends TextEditingController {
  _MetatagController({super.text});

  static final _metatag = RegExp(r'^(age|date):');

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    required bool withComposing,
    TextStyle? style,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return switch (_metatag.firstMatch(text)) {
      final m? => TextSpan(
        style: style,
        children: [
          TextSpan(
            text: m[0],
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Color.lerp(
                colorScheme.primary,
                colorScheme.onSurface,
                0.55,
              ),
              background: Paint()
                ..color = colorScheme.primary.withValues(alpha: 0.28),
            ),
          ),
          TextSpan(text: text.substring(m.end)),
        ],
      ),
      null => super.buildTextSpan(
        context: context,
        withComposing: withComposing,
        style: style,
      ),
    };
  }
}
