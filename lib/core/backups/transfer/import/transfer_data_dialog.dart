// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../settings/providers.dart';
import '../../../settings/types.dart';
import '../../../widgets/widgets.dart';
import '../../widgets/import_summary.dart';
import 'import_data_notifier.dart';

class TransferDataDialog extends ConsumerWidget {
  const TransferDataDialog({
    required this.url,
    super.key,
  });

  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Kurumi.themeOf(context);
    final step = ref.watch(importDataProvider(url).select((s) => s.step));

    return KurumiDialog(
      color: theme.colorScheme.surfaceContainerLow,
      dismissible: false,
      child: Theme(
        data: Kurumi.themeOf(context).copyWith(
          listTileTheme: theme.listTileTheme.copyWith(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 4,
            ),
          ),
        ),
        child: SingleChildScrollView(
          child: switch (step) {
            ImportStep.selection => SelectDataStep(url: url),
            _ => ImportingStep(
              url: url,
            ),
          },
        ),
      ),
    );
  }
}

class ImportingStep extends ConsumerWidget {
  const ImportingStep({
    required this.url,
    super.key,
  });

  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final tasks = ref.watch(importDataProvider(url).select((s) => s.tasks));
    final finished = ref.watch(
      importDataProvider(url).select((v) => v.step == ImportStep.done),
    );
    final strings = context.t.settings.backup_and_restore;
    final hasErrors = tasks.any((task) => task.importStatus is ImportError);

    final theme = Kurumi.themeOf(context);
    final colorScheme = theme.colorScheme;
    final reloadPayload = ref.watch(
      importDataProvider(url).select((s) => s.reloadPayload),
    );
    final forceRestart = ref.watch(
      importDataProvider(url).select((s) => s.forceReload),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(
          !finished
              ? strings.importing
              : hasErrors
              ? strings.partial
              : strings.received,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              ...tasks.map((task) {
                return switch (task.importStatus) {
                  ImportNotStarted _ => Text(task.name),
                  Importing _ => Row(
                    children: [
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(task.name),
                    ],
                  ),
                  ImportQueued _ => Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(width: 28),
                      Text(
                        task.name,
                        style: TextStyle(
                          color: colorScheme.hintColor,
                        ),
                      ),
                    ],
                  ),
                  ImportNoData _ => Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      KurumiIcon(
                        KurumiIcons.remove,
                        color: context.kurumiColors.contentSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(task.name),
                            Text(
                              context.t.generic.errors.no_data,
                              style: context.kurumiText.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  final ImportError error => Row(
                    children: [
                      KurumiIcon(
                        KurumiIcons.closeLegacy,
                        color: colorScheme.error,
                      ),
                      const SizedBox(width: 4),
                      Text(task.name),
                      const SizedBox(width: 8),
                      Tooltip(
                        message: error.message,
                        triggerMode: TooltipTriggerMode.tap,
                        showDuration: const Duration(seconds: 5),
                        child: KurumiIcon(
                          KurumiIcons.errorLegacy,
                          size: 16,
                          color: colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                  ImportDone _ => Row(
                    children: [
                      KurumiIcon(
                        KurumiIcons.checkLegacy,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(task.name),
                    ],
                  ),
                };
              }),
            ],
          ),
        ),
        if (!finished)
          _buildCancelButton(context, finished, reloadPayload, settings)
        else if (forceRestart)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'PLEASE CLOSE AND REOPEN THE APP'.hc,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(
                    alpha: 0.2,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    KurumiIcon(
                      KurumiIcons.infoLegacy,
                      color: colorScheme.error,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'This is required to apply all changes and prevent data corruption.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          )
        else if (reloadPayload != null)
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                onPressed: () {
                  Reboot.start(
                    context,
                    RebootData(
                      config: reloadPayload.selectedConfig,
                      configs: reloadPayload.configs,
                      settings: reloadPayload.settings ?? settings,
                    ),
                  );
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'Restart App',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _buildCancelButton(
                context,
                finished,
                reloadPayload,
                settings,
              ),
            ],
          )
        else
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                context.t.generic.done,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCancelButton(
    BuildContext context,
    bool finished,
    ReloadPayload? reloadPayload,
    Settings settings,
  ) {
    return !finished
        ? FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                context.t.generic.action.cancel,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          )
        : ElevatedButton(
            onPressed: () async {
              final navigator = Navigator.of(context);

              final result = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('App Restart Required'.hc),
                  content: Text(
                    'To apply all changes, the app needs to restart.\n\nContinue without restarting? Some features may not work properly.'
                        .hc,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop(true);
                      },
                      child: Text('Continue Anyway'.hc),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop(false);
                      },
                      child: Text('Restart Now'.hc),
                    ),
                  ],
                ),
              );

              if (result == null) return;

              if (result) {
                navigator.pop();
              } else {
                if (context.mounted && reloadPayload != null) {
                  Reboot.start(
                    context,
                    RebootData(
                      config: reloadPayload.selectedConfig,
                      configs: reloadPayload.configs,
                      settings: reloadPayload.settings ?? settings,
                    ),
                  );
                }
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Close',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Kurumi.themeOf(context).colorScheme.onSurface,
                ),
              ),
            ),
          );
  }
}

class SelectDataStep extends ConsumerWidget {
  const SelectDataStep({
    required this.url,
    super.key,
  });

  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(importDataProvider(url));
    final options = state.tasks;
    final notifier = ref.watch(importDataProvider(url).notifier);
    final serverCheckNotifier = ref.watch(serverCheckProvider(url).notifier);
    final serverCheckStatus = ref.watch(serverCheckProvider(url));

    ref.listen(serverCheckProvider(url), (prev, next) {
      if (prev == ServerCheckStatus.checking &&
          next == ServerCheckStatus.available) {
        notifier.startImport();
      }
    });

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(
          context
              .t
              .settings
              .backup_and_restore
              .receive_data
              .choose_data_to_import,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => notifier.selectAllTasks(),
              child: Text(context.t.select.select_all),
            ),
            TextButton(
              onPressed: () => notifier.deselectAllTasks(),
              child: Text(context.t.select.deselect_all),
            ),
          ],
        ),
        ImportSummary(
          selected: options
              .where((e) => e.status == SelectStatus.selected)
              .length,
          total: options.length,
        ),
        const SizedBox(height: 8),
        ...options.map(
          (e) => CheckboxListTile(
            title: Text(e.name),
            subtitle: Text(importEffect(context, e.id)),
            value: e.status == SelectStatus.selected,
            onChanged: (value) {
              if (value == null) return;

              notifier.toggleTask(e.id);
            },
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: state.atLeastOneSelected
              ? switch (serverCheckStatus) {
                  ServerCheckStatus.initial => () {
                    serverCheckNotifier.check();
                  },
                  ServerCheckStatus.available => () {
                    notifier.startImport();
                  },
                  ServerCheckStatus.unavailable => () {
                    serverCheckNotifier.check();
                  },
                  _ => null,
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              switch (serverCheckStatus) {
                ServerCheckStatus.initial =>
                  context.t.settings.backup_and_restore.import,
                ServerCheckStatus.available =>
                  context.t.settings.backup_and_restore.import,
                ServerCheckStatus.checking => 'Verifying...',
                ServerCheckStatus.unavailable => context.t.generic.action.retry,
              },
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              context.t.generic.action.cancel,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Kurumi.themeOf(context).colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> showTransferOptionsDialog(
  BuildContext context, {
  required String url,
}) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => TransferDataDialog(
      url: url,
    ),
  );
}
