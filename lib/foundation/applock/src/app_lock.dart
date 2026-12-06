// Dart imports:
import 'dart:async';
import 'dart:ui';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../loggers.dart';
import '../../pincode/pincode.dart';
import 'app_lock_capabilities.dart';
import 'app_lock_session.dart';
import 'app_lock_type.dart';
import 'app_privacy_platform.dart';
import 'biometrics.dart';
import 'device_authenticator.dart';

class AppLock extends ConsumerStatefulWidget {
  const AppLock({
    required this.child,
    required this.type,
    required this.timeout,
    required this.onDisable,
    super.key,
    this.hideAppPreviewWhenBackgrounded = true,
  });

  final AppLockType type;
  final Duration timeout;
  final bool hideAppPreviewWhenBackgrounded;
  final VoidCallback onDisable;
  final Widget child;

  @override
  ConsumerState<AppLock> createState() => _AppLockState();
}

class _AppLockState extends ConsumerState<AppLock> with WidgetsBindingObserver {
  late final bool _hasNativePrivacyCover;
  late final _session = AppLockSession(
    config: _config,
    now: DateTime.now,
  );
  late var _buildProtectedContent = !_session.locked;
  var _authenticationFailed = false;

  AppLockSessionConfig get _config => AppLockSessionConfig(
    type: widget.type,
    timeout: widget.timeout,
    hideAppPreviewWhenBackgrounded: widget.hideAppPreviewWhenBackgrounded,
  );

  @override
  void initState() {
    super.initState();
    _hasNativePrivacyCover = ref
        .read(appLockCapabilitiesProvider)
        .nativePrivacyCover;
    WidgetsBinding.instance.addObserver(this);
    unawaited(_syncNativePrivacyCover());
    _schedulePendingBiometricPrompt();
  }

  @override
  void didUpdateWidget(covariant AppLock oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.hideAppPreviewWhenBackgrounded !=
        widget.hideAppPreviewWhenBackgrounded) {
      unawaited(_syncNativePrivacyCover());
    }

    setState(() {
      _session.updateConfig(_config);
      if (!_session.locked) {
        _buildProtectedContent = true;
      }
    });
    _schedulePendingBiometricPrompt();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_hasNativePrivacyCover) {
      unawaited(AppPrivacyPlatform.setPrivacyCoverEnabled(false));
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _session.locked) {
      ref.invalidate(biometricDeviceSupportProvider);
    }
    setState(() => _session.didChangeAppLifecycleState(state));
    _schedulePendingBiometricPrompt();
  }

  void _schedulePendingBiometricPrompt() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !_session.takeBiometricPrompt()) return;

      final canUse = await ref
          .read(canUseBiometricLockProvider.future)
          .catchError((_) => false);
      if (!canUse || !mounted || !_session.locked) return;

      await _authenticate(ref.read(deviceAuthenticatorProvider));
    });
  }

  Future<void> _syncNativePrivacyCover() async {
    if (!_hasNativePrivacyCover) return;

    await AppPrivacyPlatform.setPrivacyCoverEnabled(
      widget.hideAppPreviewWhenBackgrounded,
    );
  }

  Future<void> _authenticate(DeviceAuthenticator deviceAuthenticator) async {
    if (_session.authenticating) return;

    final logger = ref.read(loggerProvider)
      ..info('Local Auth', 'Authenticating...');

    setState(() {
      _session.startAuthentication();
      _authenticationFailed = false;
    });

    try {
      final didAuthenticate = await startAuthenticate(
        deviceAuthenticator,
        localizedReason:
            context.t.settings.privacy.app_lock.authenticate_reason,
      );

      if (didAuthenticate && mounted) {
        logger.info('Local Auth', 'Authenticated');
        setState(() {
          _session.unlock();
          _buildProtectedContent = true;
        });
      }
    } catch (e) {
      logger.error('Local Auth', 'Failed to authenticate: $e');
      ref.invalidate(biometricDeviceSupportProvider);
      if (mounted) setState(() => _authenticationFailed = true);
    } finally {
      if (mounted) {
        setState(_session.finishAuthentication);
      }
    }
  }

  void _unlock() {
    setState(() {
      _session.unlock();
      _buildProtectedContent = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_buildProtectedContent) widget.child else const SizedBox.expand(),
        if (_buildProtectedContent &&
            _session.privacyCoverVisible &&
            !_session.locked)
          const Positioned.fill(
            child: AppPrivacyCover(),
          ),
        if (_session.locked)
          Positioned.fill(
            child: _LockSurface(
              type: widget.type,
              authenticating: _session.authenticating,
              authenticationFailed: _authenticationFailed,
              onBiometricUnlock: () =>
                  _authenticate(ref.read(deviceAuthenticatorProvider)),
              onPinUnlocked: _unlock,
              onDisable: widget.onDisable,
            ),
          ),
      ],
    );
  }
}

class _LockSurface extends ConsumerWidget {
  const _LockSurface({
    required this.type,
    required this.authenticating,
    required this.authenticationFailed,
    required this.onBiometricUnlock,
    required this.onPinUnlocked,
    required this.onDisable,
  });

  final AppLockType type;
  final bool authenticating;
  final bool authenticationFailed;
  final VoidCallback onBiometricUnlock;
  final VoidCallback onPinUnlocked;
  final VoidCallback onDisable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.surface,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            const padding = EdgeInsets.fromLTRB(20, 32, 20, 24);
            final minimumContentHeight = constraints.maxHeight > 56
                ? constraints.maxHeight - 56
                : 0.0;

            return SingleChildScrollView(
              padding: padding,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minimumContentHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: switch (type) {
                      AppLockType.pin => _PinLockSurface(
                        authenticating: authenticating,
                        authenticationFailed: authenticationFailed,
                        onUnlocked: onPinUnlocked,
                        onDeviceUnlock: onBiometricUnlock,
                        onDisable: onDisable,
                      ),
                      AppLockType.biometrics => ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 380),
                        child: _BiometricLockSurface(
                          authenticating: authenticating,
                          authenticationFailed: authenticationFailed,
                          onUnlock: onBiometricUnlock,
                          onDisable: onDisable,
                        ),
                      ),
                      AppLockType.none => const SizedBox.shrink(),
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PinLockSurface extends ConsumerStatefulWidget {
  const _PinLockSurface({
    required this.authenticating,
    required this.authenticationFailed,
    required this.onUnlocked,
    required this.onDeviceUnlock,
    required this.onDisable,
  });

  final bool authenticating;
  final bool authenticationFailed;
  final VoidCallback onUnlocked;
  final VoidCallback onDeviceUnlock;
  final VoidCallback onDisable;

  @override
  ConsumerState<_PinLockSurface> createState() => _PinLockSurfaceState();
}

class _PinLockSurfaceState extends ConsumerState<_PinLockSurface> {
  late final repository = ref.read(pinCredentialRepositoryProvider);
  late final Future<bool> hasPin = repository.hasPin();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: hasPin,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError || snapshot.data != true) {
          return ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: _BiometricLockSurface(
              authenticating: widget.authenticating,
              authenticationFailed: widget.authenticationFailed,
              onUnlock: widget.onDeviceUnlock,
              onDisable: widget.onDisable,
            ),
          );
        }

        return PinUnlockPanel(
          title: context.t.settings.privacy.app_lock.unlock_app,
          onSubmit: repository.verifyPin,
          onUnlocked: widget.onUnlocked,
          onDeviceUnlock:
              (ref.watch(canUseBiometricLockProvider).valueOrNull ?? false)
              ? widget.onDeviceUnlock
              : null,
        );
      },
    );
  }
}

class _BiometricLockSurface extends ConsumerWidget {
  const _BiometricLockSurface({
    required this.authenticating,
    required this.authenticationFailed,
    required this.onUnlock,
    required this.onDisable,
  });

  final bool authenticating;
  final bool authenticationFailed;
  final VoidCallback onUnlock;
  final VoidCallback onDisable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(canUseBiometricLockProvider)
        .when(
          data: (canUse) {
            if (!canUse) {
              return _UnverifiableLock(onDisable: onDisable);
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.t.settings.privacy.app_lock.authenticate_to_use_app,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                IconButton(
                  onPressed: authenticating ? null : onUnlock,
                  icon: KurumiIcon(
                    KurumiIcons.biometrics,
                    size: 72,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                // Reserved so the prompt opening doesn't shift the layout.
                SizedBox.square(
                  dimension: 36,
                  child: authenticating
                      ? const CircularProgressIndicator()
                      : null,
                ),
                if (authenticationFailed && !authenticating)
                  Text(
                    context
                        .t
                        .settings
                        .privacy
                        .app_lock
                        .biometric_failed_description,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            );
          },
          loading: () => const DelayedRenderWidget(
            delay: Duration(milliseconds: 500),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stack) => _UnverifiableLock(onDisable: onDisable),
        );
  }
}

class _UnverifiableLock extends ConsumerWidget {
  const _UnverifiableLock({
    required this.onDisable,
  });

  final VoidCallback onDisable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLock = context.t.settings.privacy.app_lock;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LockMessage(
          icon: KurumiIcons.lock.data,
          title: appLock.biometric_unavailable,
          message: appLock.unverifiable_description,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => ref.invalidate(biometricDeviceSupportProvider),
          child: Text(context.t.generic.action.retry),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: onDisable,
          child: Text(appLock.turn_off),
        ),
      ],
    );
  }
}

class AppPrivacyCover extends StatelessWidget {
  const AppPrivacyCover({super.key});

  static const _blurSigma = 96.0;
  static const _scrimOpacity = 0.42;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
        child: ColoredBox(
          color: colorScheme.scrim.withValues(alpha: _scrimOpacity),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _LockMessage extends StatelessWidget {
  const _LockMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 56,
          color: colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: colorScheme.outline),
        ),
      ],
    );
  }
}

class DelayedRenderWidget extends StatefulWidget {
  const DelayedRenderWidget({
    required this.delay,
    required this.child,
    super.key,
    this.placeholder,
  });

  final Duration delay;
  final Widget? placeholder;
  final Widget child;

  @override
  State<DelayedRenderWidget> createState() => _DelayedRenderWidgetState();
}

class _DelayedRenderWidgetState extends State<DelayedRenderWidget> {
  late Timer? _timer;
  var _shouldRender = false;

  @override
  void initState() {
    super.initState();

    _timer = Timer(
      widget.delay,
      () {
        setState(() {
          _shouldRender = true;
        });
      },
    );
  }

  @override
  void dispose() {
    super.dispose();
    _timer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return _shouldRender
        ? widget.child
        : widget.placeholder ?? const SizedBox.shrink();
  }
}
