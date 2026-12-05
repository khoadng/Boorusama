// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../../foundation/permissions/local_network.dart';
import '../../../../local_network/providers.dart';
import '../../../../local_network/types.dart';
import '../../../config/types.dart';
import '../providers/providers.dart';

class LocalNetworkNote extends ConsumerWidget {
  const LocalNetworkNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(localNetworkStatusProvider).value;

    if (status == null || status.allowsAccess) return const SizedBox.shrink();

    final config = ref.watch(
      editBooruConfigProvider(ref.watch(editBooruConfigIdProvider)),
    );
    final hosts = ref.watchLocalHosts(
      resolveFirstHopHosts(
        url: config.url,
        proxy: config.proxySettingsTyped,
        network: config.networkSettingsTyped,
      ),
    );

    if (hosts.isEmpty) return const SizedBox.shrink();

    final theme = Kurumi.themeOf(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Symbols.info, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.t.local_network.local_address_note,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
