// Package imports:
import 'package:booru_clients/hydrus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../core/configs/config/types.dart';
import '../client_provider.dart';
import 'types.dart';

class HydrusFileDomainsNotifier
    extends
        AutoDisposeFamilyAsyncNotifier<
          List<HydrusFileDomain>,
          BooruConfigAuth
        > {
  @override
  Future<List<HydrusFileDomain>> build(BooruConfigAuth arg) async {
    final services = await ref
        .watch(hydrusClientProvider(arg))
        .getServicesCached();

    return [
      for (final type in const [
        ServiceType.localFileDomain,
        ServiceType.trash,
      ])
        for (final service in services)
          if (service.type == type)
            HydrusFileDomain(key: service.key, name: service.name),
    ];
  }
}

final hydrusFileDomainsProvider = AsyncNotifierProvider.autoDispose
    .family<HydrusFileDomainsNotifier, List<HydrusFileDomain>, BooruConfigAuth>(
      HydrusFileDomainsNotifier.new,
    );
