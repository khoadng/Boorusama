// Package imports:
import 'package:equatable/equatable.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../configs/config/types.dart';
import '../settings/types.dart';

class RebootData extends Equatable {
  const RebootData({
    required this.config,
    required this.configs,
    required this.settings,
  });
  final BooruConfig config;
  final Settings settings;
  final List<BooruConfig> configs;

  @override
  List<Object?> get props => [config, configs, settings];
}

class Reboot extends StatefulWidget {
  const Reboot({
    required this.initialData,
    required this.builder,
    super.key,
  });

  final RebootData initialData;

  final Widget Function(
    BuildContext context,
    RebootData rebootData,
    // Need to pass a key to force child rebuild
    Key uniqueKey,
  )
  builder;

  @override
  State<Reboot> createState() => _RebootState();

  static void start(
    BuildContext context,
    RebootData? rebootData,
  ) {
    context.findAncestorStateOfType<_RebootState>()!.restartApp(rebootData);
  }
}

class _RebootState extends State<Reboot> {
  Key? _key = UniqueKey();
  late var _rebootData = widget.initialData;

  void restartApp(RebootData? rebootData) {
    setState(() {
      if (rebootData != null) {
        _rebootData = rebootData;
      }
      _key = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final key = _key;
    if (key == null) {
      // Flutter disposes the old subtree at the end of the frame. Mounting its
      // replacement in that same frame would share Hive boxes and overlap the
      // downloader's single-subscription stream with the outgoing scope.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _key = UniqueKey());
      });
      return const SizedBox.shrink();
    }
    return KeyedSubtree(
      key: key,
      child: widget.builder(context, _rebootData, key),
    );
  }
}
