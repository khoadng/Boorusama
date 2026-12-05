// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../foundation/networking/local_address.dart';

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
