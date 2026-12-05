// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../cache/misc_data_store.dart';

enum LandingSection { metatags, favorites, trending, history }

final foldedLandingSectionsProvider =
    NotifierProvider.family<
      FoldedLandingSectionsNotifier,
      Set<LandingSection>,
      int
    >(FoldedLandingSectionsNotifier.new);

class FoldedLandingSectionsNotifier
    extends FamilyNotifier<Set<LandingSection>, int> {
  String get _key => 'search_landing_folded_sections_$arg';

  @override
  Set<LandingSection> build(int arg) => switch (_decode(
    ref.watch(miscDataStoreProvider).get(_key),
  )) {
    final List<dynamic> names => {
      for (final name in names.whereType<String>())
        ?LandingSection.values.asNameMap()[name],
    },
    _ => const {},
  };

  Future<void> toggle(LandingSection section) => _save(
    state.contains(section)
        ? ({...state}..remove(section))
        : {...state, section},
  );

  Future<void> unfold(LandingSection section) async {
    if (!state.contains(section)) return;
    await _save({...state}..remove(section));
  }

  Future<void> _save(Set<LandingSection> sections) async {
    state = sections;
    await ref
        .read(miscDataStoreProvider)
        .put(_key, jsonEncode([for (final s in sections) s.name]));
  }
}

Object? _decode(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  try {
    return jsonDecode(raw);
  } on FormatException {
    return null;
  }
}
