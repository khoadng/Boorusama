// Flutter imports:
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

enum LocalNetworkStatus {
  notRequired,
  granted,
  notAsked,
  denied,
  blocked;

  static LocalNetworkStatus parse(String? value) => switch (value) {
    'granted' => granted,
    'notAsked' => notAsked,
    'denied' => denied,
    'blocked' => blocked,
    _ => notRequired,
  };

  bool get allowsAccess => switch (this) {
    notRequired || granted => true,
    notAsked || denied || blocked => false,
  };
}

abstract interface class LocalNetworkAccess {
  Future<LocalNetworkStatus> status();
  Future<LocalNetworkStatus> request();
  Future<void> openSettings();
}

final class UnrestrictedLocalNetworkAccess implements LocalNetworkAccess {
  const UnrestrictedLocalNetworkAccess();

  @override
  Future<LocalNetworkStatus> status() async => LocalNetworkStatus.notRequired;

  @override
  Future<LocalNetworkStatus> request() async => LocalNetworkStatus.notRequired;

  @override
  Future<void> openSettings() async {}
}

final class AndroidLocalNetworkAccess implements LocalNetworkAccess {
  const AndroidLocalNetworkAccess();

  static const _channel = MethodChannel('local_network_permission');

  @override
  Future<LocalNetworkStatus> status() => _invoke('status');

  @override
  Future<LocalNetworkStatus> request() => _invoke('request');

  @override
  Future<void> openSettings() => openAppSettings();

  Future<LocalNetworkStatus> _invoke(String method) async {
    try {
      return LocalNetworkStatus.parse(
        await _channel.invokeMethod<String>(method),
      );
    } on MissingPluginException {
      return LocalNetworkStatus.notRequired;
    }
  }
}

final localNetworkAccessProvider = Provider<LocalNetworkAccess>(
  (_) => const UnrestrictedLocalNetworkAccess(),
  name: 'localNetworkAccessProvider',
);

class LocalNetworkStatusNotifier extends AsyncNotifier<LocalNetworkStatus> {
  LocalNetworkAccess get _access => ref.read(localNetworkAccessProvider);

  @override
  Future<LocalNetworkStatus> build() {
    final listener = AppLifecycleListener(onResume: _refresh);
    ref.onDispose(listener.dispose);

    return ref.watch(localNetworkAccessProvider).status();
  }

  Future<void> _refresh() async {
    final status = await _access.status();
    if (state.value != status) state = AsyncData(status);
  }

  Future<void> request() async {
    try {
      state = AsyncData(await _access.request());
    } on PlatformException {
      await _refresh();
    }
  }

  Future<void> openSettings() => _access.openSettings();
}

final localNetworkStatusProvider =
    AsyncNotifierProvider<LocalNetworkStatusNotifier, LocalNetworkStatus>(
      LocalNetworkStatusNotifier.new,
      name: 'localNetworkStatusProvider',
    );
