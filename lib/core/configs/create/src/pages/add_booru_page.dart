// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../analytics/providers.dart';
import '../../../../boorus/booru/providers.dart';
import '../../../../boorus/booru/types.dart';
import '../../../../boorus/engine/providers.dart';
import '../../../config/types.dart';
import '../types/edit_booru_config_id.dart';
import '../widgets/booru_url_form.dart';
import 'add_unknown_booru_page.dart';
import 'create_booru_config_scaffold.dart';

class AddBooruPage extends ConsumerStatefulWidget {
  const AddBooruPage({
    required this.setCurrentBooruOnSubmit,
    super.key,
    this.backgroundColor,
    this.initialConfigId,
  });

  final bool setCurrentBooruOnSubmit;
  final Color? backgroundColor;
  final EditBooruConfigId? initialConfigId;

  @override
  ConsumerState<AddBooruPage> createState() => _AddBooruPageState();
}

class _AddBooruPageState extends ConsumerState<AddBooruPage> {
  late EditBooruConfigId? configId = widget.initialConfigId;

  @override
  Widget build(BuildContext context) {
    final booruDb = ref.watch(booruDbProvider);

    return switch (configId) {
      null => AnalyticsInitStateHook(
        screenName: 'config/url_input',
        child: AddBooruPageInternal(
          backgroundColor: widget.backgroundColor,
          setCurrentBooruOnSubmit: widget.setCurrentBooruOnSubmit,
          onBooruSubmit: (url) => setState(() {
            configId = EditBooruConfigId.newSite(url, booruDb);
          }),
        ),
      ),
      EditBooruConfigId(booruType: BooruType.unknown) && final id =>
        CreateBooruConfigScope(
          id: id,
          config: BooruConfig.defaultConfig(
            booruType: id.booruType,
            url: id.url,
            customDownloadFileNameFormat: null,
          ),
          child: AnalyticsInitStateHook(
            screenName: 'config/create_unknown_booru',
            child: AddUnknownBooruPage(
              setCurrentBooruOnSubmit: widget.setCurrentBooruOnSubmit,
              backgroundColor: widget.backgroundColor,
            ),
          ),
        ),
      final id => _buildNewKnownBooru(id),
    };
  }

  Widget _buildNewKnownBooru(EditBooruConfigId configId) {
    final defaultConfig = BooruConfig.defaultConfig(
      booruType: configId.booruType,
      url: configId.url,
      customDownloadFileNameFormat: null,
    );
    final booruBuilder = ref
        .watch(booruBuilderProvider(defaultConfig.auth))
        ?.createConfigPageBuilder;

    return booruBuilder != null
        ? AddKnownBooru(
            child: booruBuilder(
              context,
              configId,
              backgroundColor: widget.backgroundColor,
            ),
          )
        : Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: Text('Not implemented'),
            ),
          );
  }
}

class AnalyticsInitStateHook extends ConsumerStatefulWidget {
  const AnalyticsInitStateHook({
    required this.screenName,
    required this.child,
    super.key,
  });

  final String screenName;
  final Widget child;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _AnalyticsInitStateHookState();
}

class _AnalyticsInitStateHookState
    extends ConsumerState<AnalyticsInitStateHook> {
  @override
  void initState() {
    super.initState();

    ref
        .read(analyticsProvider)
        .whenData(
          (analytics) => analytics?.logScreenView(widget.screenName),
        );
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

// Need to be stateful to keep the state for analytics
class AddKnownBooru extends ConsumerStatefulWidget {
  const AddKnownBooru({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  ConsumerState<AddKnownBooru> createState() => _AddKnownBooruState();
}

class _AddKnownBooruState extends ConsumerState<AddKnownBooru> {
  @override
  Widget build(BuildContext context) {
    return AnalyticsInitStateHook(
      screenName: 'config/create_known_booru',
      child: widget.child,
    );
  }
}

class AddBooruPageInternal extends ConsumerStatefulWidget {
  const AddBooruPageInternal({
    required this.setCurrentBooruOnSubmit,
    super.key,
    this.backgroundColor,
    this.onBooruSubmit,
  });

  final bool setCurrentBooruOnSubmit;
  final Color? backgroundColor;
  final void Function(String url)? onBooruSubmit;

  @override
  ConsumerState<AddBooruPageInternal> createState() =>
      _AddBooruPageInternalState();
}

class _AddBooruPageInternalState extends ConsumerState<AddBooruPageInternal> {
  @override
  Widget build(BuildContext context) {
    return Material(
      color: widget.backgroundColor,
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: MediaQuery.viewPaddingOf(context).top,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      context.t.booru.add_a_booru_site,
                      style: Kurumi.themeOf(context).textTheme.headlineSmall!
                          .copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: Navigator.of(context).pop,
                    icon: const Icon(Symbols.close),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(
              thickness: 2,
              endIndent: 16,
              indent: 16,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              child: BooruUrlForm(
                autofocus: true,
                onSubmit: (url) => widget.onBooruSubmit?.call(url),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
