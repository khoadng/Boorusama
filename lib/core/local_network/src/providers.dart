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
  Future<bool> ensureLocalNetworkAccess(
    Iterable<String> hosts, {
    Future<bool> Function(List<String> localHosts)? explain,
  }) async {
    final status = await read(localNetworkStatusProvider.future);
    if (status.allowsAccess) return true;

    final localHosts = [
      for (final host in hosts)
        if (await read(isLocalHostProvider(host).future)) host,
    ];
    if (localHosts.isEmpty) return true;

    if (status == LocalNetworkStatus.blocked) return false;

    if (status == LocalNetworkStatus.notAsked && explain != null) {
      if (!await explain(localHosts)) return false;
    }

    await read(localNetworkStatusProvider.notifier).request();
    return read(localNetworkStatusProvider).value?.allowsAccess ?? false;
  }
}
