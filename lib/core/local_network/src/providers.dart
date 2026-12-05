// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../foundation/networking/local_address.dart';
import '../../../foundation/permissions/local_network.dart';

final isLocalHostProvider = FutureProvider.family<bool, String>(
  (ref, host) => isLocalHost(host, lookup: ref.watch(hostLookupProvider)),
  name: 'isLocalHostProvider',
);

extension LocalHostsRefX on WidgetRef {
  List<String> watchLocalHosts(Iterable<String> hosts) => [
    for (final host in hosts)
      if (watch(isLocalHostProvider(host)).value ?? false) host,
  ];
}

extension LocalNetworkAccessRefX on WidgetRef {
  Future<bool> ensureLocalNetworkAccess(Iterable<String> hosts) async {
    final status = await read(localNetworkStatusProvider.future);
    if (status.allowsAccess) return true;

    final local = await Future.wait(
      hosts.map((host) => read(isLocalHostProvider(host).future)),
    );
    if (!local.contains(true)) return true;

    if (status == LocalNetworkStatus.blocked) return false;

    await read(localNetworkStatusProvider.notifier).request();
    return read(localNetworkStatusProvider).value?.allowsAccess ?? false;
  }
}
