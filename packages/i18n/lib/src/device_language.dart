// Dart imports:
import 'dart:ui';

// Package imports:
import 'package:collection/collection.dart';

// Project imports:
import 'gen/languages.g.dart';
import 'language.dart';

BooruLanguage? findDeviceLanguage(
  Iterable<Locale> deviceLocales, {
  List<BooruLanguage> languages = GeneratedLanguages.all,
}) {
  for (final locale in deviceLocales) {
    if (_matchLanguage(locale, languages) case final language?) {
      return language;
    }
  }

  return null;
}

BooruLanguage? _matchLanguage(Locale device, List<BooruLanguage> languages) {
  final candidates = languages
      .where((l) => l.toLocale()?.languageCode == device.languageCode)
      .toList();

  return switch (candidates) {
    [] => null,
    [final only] => only,
    [final first, ...] =>
      candidates.firstWhereOrNull(
            (l) => l.toLocale()?.countryCode == _regionOf(device),
          ) ??
          first,
  };
}

// Chinese is chosen by script; Hong Kong and Macau default to Traditional.
String? _regionOf(Locale locale) => switch (locale) {
  Locale(languageCode: 'zh', scriptCode: 'Hant') => 'TW',
  Locale(languageCode: 'zh', scriptCode: 'Hans') => 'CN',
  Locale(languageCode: 'zh', countryCode: 'HK' || 'MO') => 'TW',
  _ => locale.countryCode,
};
