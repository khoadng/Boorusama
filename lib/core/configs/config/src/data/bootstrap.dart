// Package imports:
import 'package:hive_ce/hive.dart';

// Project imports:
import '../../../../../foundation/loggers.dart';
import '../types/booru_config_repository.dart';
import 'booru_config_repository_hive.dart';

Future<BooruConfigRepository> createBooruConfigsRepo({
  required Logger logger,
}) async {
  logger.debugBoot('Initialize booru config box');

  final booruConfigBox = await Hive.openBox<String>('booru_configs');

  logger
    ..debugBoot('Total booru config: ${booruConfigBox.length}')
    ..debugBoot('Initialize booru user repository');
  final booruUserRepo = HiveBooruConfigRepository(box: booruConfigBox);

  return booruUserRepo;
}
