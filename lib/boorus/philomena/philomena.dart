// Project imports:
import '../../core/boorus/booru/types.dart';
import '../../core/boorus/engine/types.dart';
import 'philomena_builder.dart';
import 'philomena_repository.dart';
import 'protection.dart';

BooruComponents createPhilomena() => BooruComponents(
  parser: DefaultBooruParser(
    config: BooruYamlConfigs.philomena,
  ),
  createBuilder: PhilomenaBuilder.new,
  createRepository: (ref) => PhilomenaRepository(ref: ref),
  protections: [philomenaChallengeProtection],
);
