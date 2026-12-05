// Project imports:
import '../../configs/config/types.dart';
import '../../proxy/types.dart';

Set<String> resolveFirstHopHosts({
  required String url,
  ProxySettings? proxy,
  NetworkSettings? network,
}) => switch (proxy) {
  final proxy? when proxy.enable && proxy.isValid => {proxy.host},
  _ => {
    ?Uri.tryParse(url)?.host,
    for (final override in network?.activeMediaHostOverrides ?? []) override.to,
  }..remove(''),
};

extension BooruConfigFirstHopX on BooruConfig {
  Set<String> get firstHopHosts => resolveFirstHopHosts(
    url: url,
    proxy: proxySettings,
    network: networkSettings,
  );
}
