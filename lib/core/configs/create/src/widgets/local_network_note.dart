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
  const LocalNetworkNote({
    super.key,
    this.margin = const EdgeInsets.fromLTRB(16, 8, 16, 0),
  });

  final EdgeInsetsGeometry margin;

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
    final t = context.t.local_network;
    final notifier = ref.read(localNetworkStatusProvider.notifier);

    final (:text, :action, :isError) = switch (status) {
      LocalNetworkStatus.blocked => (
        text: t.blocked_description,
        action: (
          label: context.t.settings.open_app_settings,
          onPressed: notifier.openSettings,
        ),
        isError: true,
      ),
      LocalNetworkStatus.denied => (
        text: t.denied_description,
        action: (
          label: context.t.generic.action.retry,
          onPressed: notifier.request,
        ),
        isError: true,
      ),
      _ => (text: t.local_address_note, action: null, isError: false),
    };

    final accent = isError
        ? theme.colorScheme.error
        : theme.colorScheme.primary;

    return Container(
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Symbols.wifi_off : Symbols.info,
            size: 18,
            color: accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: theme.textTheme.bodySmall),
                if (action case (:final label, :final onPressed))
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: onPressed,
                    child: Text(label),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
