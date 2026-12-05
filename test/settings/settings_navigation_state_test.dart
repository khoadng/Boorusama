// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/settings/src/providers/settings_navigation_provider.dart';
import 'package:boorusama/core/settings/src/types/settings_navigation_state.dart';

void main() {
  group('SettingsDestinationCatalog', () {
    final catalog = SettingsDestinationCatalog(
      categoryIds: const {'appearance', 'privacy'},
      parentById: const {'app_lock': 'privacy'},
    );

    final initialCases = [
      (initial: null, path: <String>[]),
      (initial: 'privacy', path: ['privacy']),
      (initial: 'app_lock', path: ['privacy', 'app_lock']),
      (initial: 'priv', path: <String>[]),
    ];
    for (final c in initialCases) {
      test('opens ${c.initial} at ${c.path}', () {
        expect(catalog.resolveInitialPath(c.initial), c.path);
      });
    }

    test('rejects unknown parents and cycles', () {
      expect(
        () => SettingsDestinationCatalog(
          categoryIds: const {'privacy'},
          parentById: const {'app_lock': 'missing'},
        ),
        throwsArgumentError,
      );
      expect(
        () => SettingsDestinationCatalog(
          parentById: const {'first': 'second', 'second': 'first'},
        ),
        throwsArgumentError,
      );
    });
  });

  group('presentation', () {
    final catalog = SettingsDestinationCatalog(
      categoryIds: const {'appearance', 'privacy'},
      parentById: const {'app_lock': 'privacy'},
    );

    final cases = [
      (
        path: <String>[],
        presentation: SettingsPresentation.compact,
        visible: <String>[],
        canGoBack: false,
      ),
      (
        path: <String>[],
        presentation: SettingsPresentation.wide,
        visible: ['appearance'],
        canGoBack: false,
      ),
      (
        path: ['privacy'],
        presentation: SettingsPresentation.compact,
        visible: ['privacy'],
        canGoBack: true,
      ),
      (
        path: ['privacy'],
        presentation: SettingsPresentation.wide,
        visible: ['privacy'],
        canGoBack: false,
      ),
      (
        path: ['privacy', 'app_lock'],
        presentation: SettingsPresentation.wide,
        visible: ['privacy', 'app_lock'],
        canGoBack: true,
      ),
    ];
    for (final c in cases) {
      test(
        '${c.presentation.name} layout at ${c.path} shows ${c.visible} '
        'and ${c.canGoBack ? 'goes back' : 'closes'} on back',
        () {
          final state = SettingsNavigationState(path: c.path);
          expect(
            state.visiblePath(presentation: c.presentation, catalog: catalog),
            c.visible,
          );
          expect(state.canGoBack(c.presentation), c.canGoBack);
        },
      );
    }
  });

  group('settingsNavigationProvider', () {
    final catalog = SettingsDestinationCatalog(
      categoryIds: const {'appearance', 'privacy'},
      parentById: const {'app_lock': 'privacy'},
    );

    test(
      'initializes synchronously and supports category, nested, and back',
      () {
        final container = ProviderContainer(
          overrides: [
            settingsDestinationCatalogProvider.overrideWithValue(catalog),
          ],
        );
        addTearDown(container.dispose);
        final seed = SettingsNavigationSeed(
          hostIdentity: 'host',
          initialPath: const ['privacy'],
        );
        final subscription = container.listen(
          settingsNavigationProvider(seed),
          (_, _) {},
          fireImmediately: true,
        );
        addTearDown(subscription.close);

        expect(container.read(settingsNavigationProvider(seed)).path, [
          'privacy',
        ]);
        final notifier = container.read(
          settingsNavigationProvider(seed).notifier,
        );
        notifier.open('app_lock');
        expect(container.read(settingsNavigationProvider(seed)).path, [
          'privacy',
          'app_lock',
        ]);
        notifier.back();
        expect(container.read(settingsNavigationProvider(seed)).path, [
          'privacy',
        ]);
        notifier.back();
        expect(container.read(settingsNavigationProvider(seed)).path, isEmpty);
        notifier.open('appearance');
        expect(container.read(settingsNavigationProvider(seed)).path, [
          'appearance',
        ]);
      },
    );

    test('reselecting a parent only leaves a nested destination', () {
      final container = ProviderContainer(
        overrides: [
          settingsDestinationCatalogProvider.overrideWithValue(catalog),
        ],
      );
      addTearDown(container.dispose);
      final seed = SettingsNavigationSeed(
        hostIdentity: 'host',
        initialPath: const ['privacy'],
      );
      final subscription = container.listen(
        settingsNavigationProvider(seed),
        (_, _) {},
      );
      addTearDown(subscription.close);
      final notifier = container.read(
        settingsNavigationProvider(seed).notifier,
      );

      notifier.open('privacy');
      final topLevelState = container.read(settingsNavigationProvider(seed));
      notifier.open('privacy');
      expect(
        container.read(settingsNavigationProvider(seed)),
        same(topLevelState),
      );
      notifier.open('app_lock');
      notifier.open('privacy');
      expect(container.read(settingsNavigationProvider(seed)).path, [
        'privacy',
      ]);
    });

    test('empty catalogs and unknown commands retain state', () {
      final container = ProviderContainer(
        overrides: [
          settingsDestinationCatalogProvider.overrideWithValue(
            SettingsDestinationCatalog(),
          ),
        ],
      );
      addTearDown(container.dispose);
      final seed = SettingsNavigationSeed(hostIdentity: 'empty');
      final subscription = container.listen(
        settingsNavigationProvider(seed),
        (_, _) {},
      );
      addTearDown(subscription.close);
      final notifier = container.read(
        settingsNavigationProvider(seed).notifier,
      );

      notifier.open('missing');
      notifier.open('missing');
      notifier.back();
      expect(container.read(settingsNavigationProvider(seed)).path, isEmpty);
    });
  });
}
