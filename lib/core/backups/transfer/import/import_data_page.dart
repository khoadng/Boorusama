// Package imports:
import 'package:coreutils/coreutils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../foundation/info/package_info.dart';
import '../../../../foundation/networking.dart';
import '../../../../foundation/version.dart';
import '../../preparation/version_mismatch_alert_dialog.dart';
import '../../servers/discovery_client.dart';
import '../../types.dart';
import '../../../local_network/widgets.dart';
import 'manual_device_input_dialog.dart';
import 'transfer_data_dialog.dart';

class ImportDataPage extends StatelessWidget {
  const ImportDataPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t.settings.backup_and_restore.receive_data.title),
      ),
      body: LocalNetworkGate(
        description: context.t.local_network.receive_description,
        child: const _NearbyDevicesView(),
      ),
    );
  }
}

class _NearbyDevicesView extends ConsumerStatefulWidget {
  const _NearbyDevicesView();

  @override
  ConsumerState<_NearbyDevicesView> createState() => _NearbyDevicesViewState();
}

class _NearbyDevicesViewState extends ConsumerState<_NearbyDevicesView> {
  List<DiscoveredService> discoveredServices = [];
  late final _client = DiscoveryClient(
    onServiceResolved: _handleServiceResolved,
    onServiceLost: _handleServiceLost,
    onError: (message) {
      if (!mounted) return;
      Kurumi.showErrorToast(context, message);
    },
  );

  @override
  void initState() {
    super.initState();

    discoverServers();
  }

  void _handleServiceResolved(DiscoveredService service) {
    if (!mounted) return;
    setState(() {
      if (!discoveredServices.any((element) => element.name == service.name)) {
        discoveredServices.add(service);
      }
    });
  }

  void _handleServiceLost(DiscoveredService service) {
    if (!mounted) return;
    setState(() {
      discoveredServices.removeWhere((element) => element.name == service.name);
    });
  }

  @override
  void dispose() {
    super.dispose();

    _client.stopDiscovery();
  }

  Future<void> discoverServers() {
    return _client.startDiscovery();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final currentVersion = ref.watch(appVersionProvider);
    // Discovery can return our own cached announcement after leaving Send.
    final localIp = ref.watch(localIPAddressProvider).valueOrNull;
    final nearbyDevices = discoveredServices.where(
      (service) => service.resolvedHost != localIp,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context
                    .t
                    .settings
                    .backup_and_restore
                    .receive_data
                    .nearby_devices,
                style: Kurumi.themeOf(context).textTheme.titleLarge,
              ),
              IconButton(
                icon: const KurumiIcon(KurumiIcons.addLegacy),
                onPressed: () async {
                  final uri = await showGeneralDialog<Uri>(
                    context: context,
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        const ManualDeviceInputDialog(),
                  );

                  if (uri == null) return;

                  if (context.mounted) {
                    await showTransferOptionsDialog(
                      context,
                      url: uri.toString(),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (nearbyDevices.isNotEmpty)
            Column(
              children: nearbyDevices.map((service) {
                final appVersion = Version.tryParse(
                  service.attributes['version'] ?? '',
                );
                final url = service.url;

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),
                  margin: const EdgeInsets.symmetric(
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    title: Text(
                      service.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      context.t.generic.version(
                        version: appVersion ?? 'unknown',
                      ),
                    ),
                    trailing: TextButton(
                      child: Text(
                        context.t.settings.backup_and_restore.import,
                      ),
                      onPressed: () async {
                        final version = appVersion;

                        if (version == null) {
                          Kurumi.showErrorToast(
                            context,
                            "Couldn't determine this device's version, aborting."
                                .hc,
                          );
                          return;
                        }

                        if (currentVersion == null) {
                          Kurumi.showErrorToast(
                            context,
                            "Couldn't determine the current version, aborting."
                                .hc,
                          );
                          return;
                        }

                        final shouldShowDialog =
                            currentVersion.significantlyLowerThan(
                              appVersion,
                            ) ||
                            currentVersion.significantlyHigherThan(
                              appVersion,
                            );

                        if (shouldShowDialog) {
                          final result = await showDialog(
                            context: context,
                            builder: (context) => VersionMismatchAlertDialog(
                              importVersion: version,
                              currentVersion: currentVersion,
                            ),
                          );

                          if (result == null || !result) return;
                        }

                        if (context.mounted) {
                          await showTransferOptionsDialog(
                            context,
                            url: url,
                          );
                        }
                      },
                    ),
                  ),
                );
              }).toList(),
            )
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 8,
                ),
                child: Text.rich(
                  textAlign: TextAlign.center,
                  style: Kurumi.themeOf(context).textTheme.titleSmall?.copyWith(
                    color: colorScheme.hintColor,
                  ),
                  context.t.settings.backup_and_restore.receive_data
                      .no_devices_found(
                        tapHere: (_) => const WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: KurumiIcon(
                            KurumiIcons.addLegacy,
                          ),
                        ),
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
