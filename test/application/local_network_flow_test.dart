import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

import 'package:boorusama/core/boorus/booru/types.dart';
import 'package:boorusama/core/configs/config/types.dart';
import 'package:boorusama/core/configs/create/src/pages/add_booru_page.dart';
import 'package:boorusama/core/configs/create/src/pages/add_unknown_booru_page.dart';
import 'package:boorusama/core/configs/create/src/widgets/create_booru_config_name_field.dart';
import 'package:boorusama/core/configs/create/src/widgets/create_booru_submit_button.dart';
import 'package:boorusama/core/configs/create/src/widgets/unknown_booru_submit_button.dart';
import 'package:boorusama/core/posts/listing/widgets.dart';
import 'package:boorusama/foundation/networking/local_address.dart';
import 'package:boorusama/foundation/permissions/local_network.dart';

import 'support/app_flow_driver.dart';
import 'support/app_flow_finders.dart';
import 'support/application_test_store.dart';
import 'support/fake_booru_backend.dart';
import 'support/headless_app_harness.dart';

void main() {
  testWidgets(
    'receiving data asks for local network access and continues once it is allowed in settings',
    (tester) async {
      _stubDeviceDiscovery(tester);
      final access = _FakeLocalNetworkAccess(
        LocalNetworkStatus.notAsked,
        answers: [LocalNetworkStatus.denied, LocalNetworkStatus.blocked],
      );
      final harness = await ApplicationTestStore.freshInstall().mount(
        tester,
        backend: FakeBooruBackend(),
        localNetworkAccess: access,
      );
      final t = appStrings(tester);
      await harness.settle(tester);

      await _tapText(tester, harness, t.booru.transfer_or_restore_data);
      await _tapText(tester, harness, t.settings.backup_and_restore.receive);
      expect(find.text(t.local_network.allow_title), findsOneWidget);
      expect(
        find.text(t.settings.backup_and_restore.receive_data.nearby_devices),
        findsNothing,
      );

      await _tapText(tester, harness, t.local_network.continue_action);
      expect(find.text(t.local_network.denied_title), findsOneWidget);

      await _tapText(tester, harness, t.generic.action.retry);
      expect(find.text(t.local_network.blocked_title), findsOneWidget);

      await _tapText(tester, harness, t.settings.open_app_settings);
      expect(access.settingsOpened, 1);

      access.current = LocalNetworkStatus.granted;
      await _returnToApp(tester, harness);

      expect(find.text(t.local_network.blocked_title), findsNothing);
      expect(
        find.text(t.settings.backup_and_restore.receive_data.nearby_devices),
        findsOneWidget,
      );
    },
  );

  final profileCases = [
    (
      name: 'a site at a private address',
      url: 'http://192.168.1.10:8080/',
      proxyHost: null,
      status: LocalNetworkStatus.notAsked,
      gated: true,
    ),
    (
      name: 'a site on a .local name',
      url: 'http://nas.local/',
      proxyHost: null,
      status: LocalNetworkStatus.notAsked,
      gated: true,
    ),
    (
      name: 'a site whose name resolves to a private address',
      url: 'http://nas.home/',
      proxyHost: null,
      status: LocalNetworkStatus.notAsked,
      gated: true,
    ),
    (
      name: 'a site on a carrier-grade NAT address',
      url: 'http://100.64.1.2/',
      proxyHost: null,
      status: LocalNetworkStatus.notAsked,
      gated: true,
    ),
    (
      name: 'a public site through a proxy at a private address',
      url: FakeBooruBackend.siteUrl,
      proxyHost: '192.168.1.5',
      status: LocalNetworkStatus.notAsked,
      gated: true,
    ),
    (
      name: 'a public site',
      url: FakeBooruBackend.siteUrl,
      proxyHost: null,
      status: LocalNetworkStatus.notAsked,
      gated: false,
    ),
    (
      name: 'a site at a public address',
      url: 'http://93.184.216.34/',
      proxyHost: null,
      status: LocalNetworkStatus.denied,
      gated: false,
    ),
    (
      name:
          'a site at a private address when the device does not require access',
      url: 'http://192.168.1.10:8080/',
      proxyHost: null,
      status: LocalNetworkStatus.notRequired,
      gated: false,
    ),
    (
      name: 'a site at a private address once access is allowed',
      url: 'http://192.168.1.10:8080/',
      proxyHost: null,
      status: LocalNetworkStatus.granted,
      gated: false,
    ),
  ];

  for (final c in profileCases) {
    testWidgets(
      c.gated
          ? 'a profile with ${c.name} asks for local network access before loading posts'
          : 'a profile with ${c.name} loads posts without asking',
      (tester) async {
        final backend = FakeBooruBackend();
        final store = ApplicationTestStore.withProfiles(
          _profile(backend, url: c.url, proxyHost: c.proxyHost),
        );
        final harness = await store.mount(
          tester,
          backend: backend,
          localNetworkAccess: _FakeLocalNetworkAccess(c.status),
          additionalOverrides: [
            hostLookupProvider.overrideWithValue(_lookup),
          ],
        );
        final t = appStrings(tester);

        if (c.gated) {
          await harness.pumpUntilFound(
            tester,
            find.text(t.local_network.allow_title),
          );
          expect(find.byType(SliverPostGridImageGridItem), findsNothing);
        } else {
          await harness.pumpUntilFound(
            tester,
            find.byType(SliverPostGridImageGridItem),
          );
          expect(find.text(t.local_network.allow_title), findsNothing);
        }
      },
    );
  }

  testWidgets(
    'a blocked profile can switch to another profile from the gate',
    (tester) async {
      final backend = FakeBooruBackend();
      final store = ApplicationTestStore.withProfiles(
        _profile(backend, url: 'http://192.168.1.10:8080/'),
        additional: [backend.configB],
      );
      final harness = await store.mount(
        tester,
        backend: backend,
        localNetworkAccess: _FakeLocalNetworkAccess(
          LocalNetworkStatus.blocked,
        ),
        additionalOverrides: [hostLookupProvider.overrideWithValue(_lookup)],
      );
      final t = appStrings(tester);
      await harness.pumpUntilFound(
        tester,
        find.text(t.local_network.blocked_title),
      );

      await _tapText(tester, harness, t.local_network.switch_profile);
      await _tapText(tester, harness, backend.configB.name);

      await harness.pumpUntilFound(
        tester,
        find.byType(SliverPostGridImageGridItem),
      );
      expect(find.text(t.local_network.blocked_title), findsNothing);
    },
  );

  testWidgets(
    'verifying a site on the local network explains and asks for access before connecting',
    (tester) async {
      const localSite = 'http://192.168.1.10/';
      final backend = FakeBooruBackend();
      final access = _FakeLocalNetworkAccess(
        LocalNetworkStatus.notAsked,
        answers: [LocalNetworkStatus.denied, LocalNetworkStatus.granted],
      );
      final harness = await ApplicationTestStore.withProfiles(
        backend.config,
      ).mount(tester, backend: backend, localNetworkAccess: access);
      final t = appStrings(tester);
      await harness.settle(tester);

      await AppFlowDriver(tester: tester, harness: harness).openAddProfile();
      await tester.enterText(
        find.descendant(
          of: find.byType(AddBooruPageInternal),
          matching: find.byType(EditableText),
        ),
        localSite,
      );
      await tester.pump();
      await _tapText(tester, harness, t.booru.next_step);
      await harness.pumpUntilFound(tester, find.byType(AddUnknownBooruPage));
      await tester.tap(find.byType(KurumiOptionDropDownButton<BooruType?>));
      await harness.settle(tester);
      await _tapText(tester, harness, BooruType.danbooru.displayName);
      await harness.pumpUntilFound(tester, find.byType(BooruConfigNameField));
      expect(find.text(t.local_network.local_address_note), findsOneWidget);

      final verify = find.descendant(
        of: find.byType(UnknownBooruSubmitButton),
        matching: find.byType(CreateBooruSubmitButton),
      );
      Future<void> tapVerify() async {
        await tester.ensureVisible(verify);
        await tester.tap(verify);
        await tester.pump();
        await harness.settle(tester);
      }

      await tapVerify();
      expect(find.text(t.local_network.allow_title), findsOneWidget);

      await _tapText(tester, harness, t.local_network.continue_action);
      expect(find.text(t.local_network.allow_title), findsNothing);
      expect(find.text(t.local_network.denied_description), findsOneWidget);
      expect(backend.siteValidations, isEmpty);

      await _tapText(tester, harness, t.generic.action.retry);
      expect(find.text(t.local_network.denied_description), findsNothing);
      expect(find.text(t.local_network.local_address_note), findsNothing);

      await tapVerify();
      await harness.pumpUntilFound(
        tester,
        find.text(t.booru.config_booru_confirm),
      );
      expect(backend.siteValidations.map((v) => v.siteUrl), [localSite]);
    },
  );
}

BooruConfig _profile(
  FakeBooruBackend backend, {
  required String url,
  String? proxyHost,
}) => BooruConfig.fromJson({
  ...backend.config.toJson(),
  'url': url,
  'proxySettings': ?switch (proxyHost) {
    final host? => {'type': 'socks5', 'host': host, 'port': 1080},
    null => null,
  },
});

Future<List<InternetAddress>> _lookup(String host) async => switch (host) {
  'nas.home' => [InternetAddress('10.0.0.5')],
  _ => [InternetAddress('93.184.216.34')],
};

Future<void> _tapText(
  WidgetTester tester,
  HeadlessAppHarness harness,
  String text,
) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await harness.settle(tester);
}

Future<void> _returnToApp(
  WidgetTester tester,
  HeadlessAppHarness harness,
) async {
  [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);
  await tester.pump();
  await harness.settle(tester);
}

void _stubDeviceDiscovery(WidgetTester tester) {
  final messenger = tester.binding.defaultBinaryMessenger;
  const discovery = MethodChannel('fr.skyost.bonsoir');
  final streams = <MethodChannel>[];

  messenger.setMockMethodCallHandler(discovery, (call) async {
    if (call.arguments case {'id': final id}) {
      final stream = MethodChannel('fr.skyost.bonsoir.discovery.$id');
      streams.add(stream);
      messenger.setMockMethodCallHandler(stream, (_) async => null);
    }
    return true;
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(discovery, null);
    for (final stream in streams) {
      messenger.setMockMethodCallHandler(stream, null);
    }
  });
}

final class _FakeLocalNetworkAccess implements LocalNetworkAccess {
  _FakeLocalNetworkAccess(this.current, {this.answers = const []});

  LocalNetworkStatus current;
  final List<LocalNetworkStatus> answers;
  var _asked = 0;
  var settingsOpened = 0;

  @override
  Future<LocalNetworkStatus> status() async => current;

  @override
  Future<LocalNetworkStatus> request() async => current = answers[_asked++];

  @override
  Future<void> openSettings() async => settingsOpened++;
}
