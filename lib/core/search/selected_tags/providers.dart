// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../boorus/engine/providers.dart';
import '../../configs/config/types.dart';

export 'selected_tag_controller.dart';

final tagsContainSpacesProvider = Provider.family<bool, BooruConfigAuth>(
  (ref, config) =>
      ref
          .watch(booruEngineRegistryProvider)
          .getRepository(config.booruType)
          ?.tagsContainSpaces ??
      false,
);
