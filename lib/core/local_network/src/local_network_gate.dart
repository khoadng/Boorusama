// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../foundation/permissions/local_network.dart';
import '../../configs/config/providers.dart';
import 'first_hop.dart';
import 'providers.dart';

class LocalNetworkGate extends ConsumerWidget {
  const LocalNetworkGate({
    required this.description,
    required this.child,
    super.key,
  });

  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(localNetworkStatusProvider).value) {
      final status? when !status.allowsAccess => LocalNetworkGateView(
        status: status,
        description: description,
      ),
      _ => child,
    };
  }
}

class ProfileLocalNetworkGate extends ConsumerWidget {
  const ProfileLocalNetworkGate({
    required this.child,
    required this.frame,
    super.key,
  });

  final Widget child;
  final Widget Function(
    BuildContext context,
    Widget Function(Widget? secondaryAction) gate,
  )
  frame;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(localNetworkStatusProvider).value;

    if (status == null || status.allowsAccess) return child;

    return switch (ref.watchLocalHosts(ref.watchConfig.firstHopHosts)) {
      final hosts when hosts.isNotEmpty => frame(
        context,
        (secondaryAction) => LocalNetworkGateView(
          status: status,
          description: context.t.local_network.profile_description(
            host: hosts.join(', '),
          ),
          secondaryAction: secondaryAction,
        ),
      ),
      _ => child,
    };
  }
}

class LocalNetworkGateView extends ConsumerWidget {
  const LocalNetworkGateView({
    required this.status,
    required this.description,
    super.key,
    this.secondaryAction,
  });

  final LocalNetworkStatus status;
  final String description;
  final Widget? secondaryAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Kurumi.themeOf(context);
    final t = context.t.local_network;
    final notifier = ref.read(localNetworkStatusProvider.notifier);

    final (:title, :body, :action, :onPressed, :isError) = switch (status) {
      LocalNetworkStatus.blocked => (
        title: t.blocked_title,
        body: t.blocked_description,
        action: context.t.settings.open_app_settings,
        onPressed: notifier.openSettings,
        isError: true,
      ),
      LocalNetworkStatus.denied => (
        title: t.denied_title,
        body: t.denied_description,
        action: context.t.generic.action.retry,
        onPressed: notifier.request,
        isError: true,
      ),
      _ => (
        title: t.allow_title,
        body: description,
        action: t.continue_action,
        onPressed: notifier.request,
        isError: false,
      ),
    };

    final accent = isError
        ? theme.colorScheme.error
        : theme.colorScheme.primary;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    isError ? Symbols.wifi_off : Symbols.wifi,
                    color: accent,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                body,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.hintColor,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onPressed,
                child: Text(action),
              ),
              if (secondaryAction case final secondary?) ...[
                const SizedBox(height: 4),
                secondary,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
