// Dart imports:
import 'dart:ui';

// Package imports:
import 'package:i18n/i18n.dart';

// Project imports:
import 'settings.dart';
import 'settings_repository.dart';

Future<Settings> loadStartupSettings(
  SettingsRepository repository, {
  required Iterable<Locale> deviceLocales,
}) async {
  final loaded = await repository.load().run();

  return loaded.fold(
    (error) => switch (error) {
      SettingsLoadError.tableNotFound => _createFirstLaunchSettings(
        repository,
        deviceLocales,
      ),
      _ => Future.value(Settings.defaultSettings),
    },
    Future.value,
  );
}

Future<Settings> _createFirstLaunchSettings(
  SettingsRepository repository,
  Iterable<Locale> deviceLocales,
) async {
  final settings = Settings.defaultSettings.copyWith(
    language: findDeviceLanguage(deviceLocales)?.locale,
  );

  await repository.save(settings);

  return settings;
}
