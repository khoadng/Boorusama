// Dart imports:
import 'dart:math';

// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../types/search_option_definition.dart';
import '../types/search_option_values.dart';
import '../types/search_options_controller.dart';

const _kPanelWidth = 276.0;
const _kControlMaxWidth = 176.0;

class SearchOptionsButton extends StatefulWidget {
  const SearchOptionsButton({
    required this.controller,
    required this.definitions,
    super.key,
  });

  final SearchOptionsController controller;
  final List<SearchOptionDefinition> definitions;

  @override
  State<SearchOptionsButton> createState() => _SearchOptionsButtonState();
}

class _SearchOptionsButtonState extends State<SearchOptionsButton> {
  final _anchor = AnchorController();
  late final _definitions = ValueNotifier(widget.definitions);

  @override
  void didUpdateWidget(SearchOptionsButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _definitions.value = widget.definitions;
    });
  }

  @override
  void dispose() {
    _anchor.dispose();
    _definitions.dispose();
    super.dispose();
  }

  void _showSheet() {
    Kurumi.showAppModalBottomSheet<void>(
      context: context,
      routeSettings: const RouteSettings(name: 'search_options'),
      builder: (_) => SearchOptionsSheet(
        controller: widget.controller,
        definitions: _definitions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.kurumiColors;
    final wide = context.isLargeScreen;

    return ValueListenableBuilder(
      valueListenable: widget.controller,
      builder: (context, values, _) {
        final button = IconButton(
          tooltip: context.t.search.options,
          visualDensity: wide ? VisualDensity.compact : null,
          onPressed: wide ? _anchor.toggle : _showSheet,
          icon: Badge(
            smallSize: 8,
            backgroundColor: colors.accent,
            isLabelVisible: widget.definitions.differFromDefaults(values),
            child: KurumiIcon(
              KurumiIcons.options,
              size: wide ? 20 : null,
            ),
          ),
        );

        return switch (wide) {
          false => button,
          true => KurumiAnchor(
            controller: _anchor,
            placement: Placement.bottomEnd,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            overlayBuilder: (context) => SearchOptionsPanel(
              controller: widget.controller,
              definitions: _definitions,
            ),
            child: button,
          ),
        };
      },
    );
  }
}

class SearchOptionsSheet extends StatelessWidget {
  const SearchOptionsSheet({
    required this.controller,
    required this.definitions,
    super.key,
  });

  final SearchOptionsController controller;
  final ValueListenable<List<SearchOptionDefinition>> definitions;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);

    return _OptionsBuilder(
      controller: controller,
      definitions: definitions,
      builder: (context, definitions, values) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(4),
              child: Theme(
                data: theme.copyWith(
                  listTileTheme: ListTileTheme.of(context).copyWith(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    visualDensity: VisualDensity.comfortable,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final definition in definitions)
                      switch (definition) {
                        final PickOneSearchOption option =>
                          KurumiSettingsTile<String>(
                            title: Text(option.label),
                            selectedOption: option.selected(values),
                            items: [
                              for (final choice in option.choices) choice.value,
                            ],
                            onChanged: (value) =>
                                controller.set(option.key, value),
                            optionBuilder: (value) =>
                                Text(option.labelOf(value)),
                            visualDensity: VisualDensity.compact,
                          ),
                        final ToggleSearchOption option => SwitchListTile(
                          title: Text(option.label),
                          value: option.isOn(values),
                          onChanged: (value) =>
                              controller.set(option.key, value.toString()),
                          contentPadding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                        ),
                      },
                  ],
                ),
              ),
            ),
            if (definitions.differFromDefaults(values))
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 4,
                ),
                child: FilledButton(
                  onPressed: controller.reset,
                  child: Text(context.t.generic.action.reset),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class SearchOptionsPanel extends StatelessWidget {
  const SearchOptionsPanel({
    required this.controller,
    required this.definitions,
    super.key,
  });

  final SearchOptionsController controller;
  final ValueListenable<List<SearchOptionDefinition>> definitions;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final colors = context.kurumiColors;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: min(_kPanelWidth, size.width - 24),
        maxHeight: size.height * 0.6,
      ),
      child: SizedBox(
        width: _kPanelWidth,
        child: _OptionsBuilder(
          controller: controller,
          definitions: definitions,
          builder: (context, definitions, values) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final definition in definitions)
                  _PanelRow(
                    label: definition.label,
                    control: switch (definition) {
                      final PickOneSearchOption option =>
                        KurumiOptionDropDownButton<String>(
                          value: option.selected(values),
                          margin: EdgeInsets.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          onChanged: (value) =>
                              controller.set(option.key, value),
                          items: [
                            for (final choice in option.choices)
                              DropdownMenuItem(
                                value: choice.value,
                                child: Text(
                                  choice.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      final ToggleSearchOption option => Switch(
                        value: option.isOn(values),
                        onChanged: (value) =>
                            controller.set(option.key, value.toString()),
                      ),
                    },
                  ),
                if (definitions.differFromDefaults(values)) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Divider(height: 1, color: colors.border),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                      child: TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: controller.reset,
                        child: Text(context.t.generic.action.reset),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionsBuilder extends StatelessWidget {
  const _OptionsBuilder({
    required this.controller,
    required this.definitions,
    required this.builder,
  });

  final SearchOptionsController controller;
  final ValueListenable<List<SearchOptionDefinition>> definitions;
  final Widget Function(
    BuildContext context,
    List<SearchOptionDefinition> definitions,
    SearchOptionValues values,
  )
  builder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([controller, definitions]),
      builder: (context, _) => builder(
        context,
        definitions.value,
        controller.value,
      ),
    );
  }
}

class _PanelRow extends StatelessWidget {
  const _PanelRow({
    required this.label,
    required this.control,
  });

  final String label;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: context.kurumiText.body,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _kControlMaxWidth),
              child: control,
            ),
          ],
        ),
      ),
    );
  }
}
