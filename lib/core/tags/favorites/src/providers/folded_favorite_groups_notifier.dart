// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../cache/misc_data_store.dart';

const _kFoldedGroupsKey = 'favorite_tags_folded_groups';

final foldedFavoriteGroupsProvider =
    NotifierProvider<FoldedFavoriteGroupsNotifier, Set<String>>(
      FoldedFavoriteGroupsNotifier.new,
    );

class FoldedFavoriteGroupsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => switch (_decode(
    ref.watch(miscDataStoreProvider).get(_kFoldedGroupsKey),
  )) {
    final List<dynamic> groups => {...groups.whereType<String>()},
    _ => const {},
  };

  Future<void> toggle(String group) async {
    state = state.contains(group)
        ? ({...state}..remove(group))
        : {...state, group};
    await ref
        .read(miscDataStoreProvider)
        .put(_kFoldedGroupsKey, jsonEncode(state.toList()));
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
