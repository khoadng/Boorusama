// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../foundation/networking.dart';
import '../../../local_network/widgets.dart';
import 'export_data_notifier.dart';

class ExportDataPage extends ConsumerStatefulWidget {
  const ExportDataPage({super.key});

  @override
  ConsumerState<ExportDataPage> createState() => _ExportDataPageState();
}

class _ExportDataPageState extends ConsumerState<ExportDataPage> {
  @override
  Widget build(BuildContext context) {
    final connectedToWifi = ref.watch(connectedToWifiProvider);

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && ref.exists(exportDataProvider)) {
          ref.read(exportDataProvider.notifier).stopServer();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            context.t.settings.backup_and_restore.transfer_data,
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
          ),
          child: connectedToWifi
              ? LocalNetworkGate(
                  description: context.t.local_network.send_description,
                  child: Consumer(
                    builder: (context, ref, _) => ref
                        .watch(exportDataProvider)
                        .when(
                          data: (data) => _buildBody(data),
                          error: (error, _) => Text('Error: $error'),
                          loading: () => const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                  ),
                )
              : _buildNoWifi(context),
        ),
      ),
    );
  }

  Widget _buildNoWifi(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 32,
          vertical: 8,
        ),
        child: RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: Kurumi.themeOf(context).textTheme.titleSmall?.copyWith(
              color: Kurumi.themeOf(context).colorScheme.hintColor,
            ),
            children: [
              TextSpan(
                text: context
                    .t
                    .settings
                    .backup_and_restore
                    .send_data
                    .no_networks_error,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(ExportDataState state) {
    final theme = Kurumi.themeOf(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfo(colorScheme, state),
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 8,
            horizontal: 8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Text(
                '${context.t.settings.backup_and_restore.send_data.how_to_transfer}:',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text.rich(
                context.t.settings.backup_and_restore.send_data.how_to_send(
                  settings: (_) => TextSpan(
                    text:
                        '${context.t.settings.settings} > ${context.t.settings.backup_and_restore.backup_and_restore}',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                  receive: (_) => TextSpan(
                    text: context.t.settings.backup_and_restore.receive,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),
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
                    Icon(
                      Icons.warning_rounded,
                      color: colorScheme.error,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        context
                            .t
                            .settings
                            .backup_and_restore
                            .send_data
                            .disclaimer,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfo(ColorScheme colorScheme, ExportDataState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ServerInfoTile(
            title: 'IP',
            value: state.serverUrl,
          ),
          ServerInfoTile(
            title: context.t.settings.backup_and_restore.send_data.name,
            value: state.serverName,
          ),
          ServerInfoTile(
            title: context.t.settings.backup_and_restore.send_data.version,
            value: state.appVersion,
          ),
          ServerInfoTile(
            title: context.t.settings.backup_and_restore.send_data.status.title,
            value: _buildStatus(state, context),
          ),
        ],
      ),
    );
  }

  String _buildStatus(ExportDataState state, BuildContext context) =>
      switch (state.status) {
        ServerStatus.stopped =>
          context.t.settings.backup_and_restore.send_data.status.stopped,
        ServerStatus.running =>
          context.t.settings.backup_and_restore.send_data.status.running,
        ServerStatus.broadcasting =>
          context.t.settings.backup_and_restore.send_data.status.broadcasting,
      };
}

class ServerInfoTile extends StatelessWidget {
  const ServerInfoTile({
    required this.title,
    required this.value,
    super.key,
  });

  final String value;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          SelectableText(
            value,
            style: TextStyle(
              color: theme.colorScheme.hintColor,
            ),
          ),
        ],
      ),
    );
  }
}
