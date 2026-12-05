// Package imports:
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../foundation/display.dart';
import '../../../../analytics/providers.dart';
import '../../../../boorus/booru/types.dart';
import '../../../../config_widgets/website_logo.dart';
import '../../../../posts/sources/types.dart';
import '../../../../premiums/providers.dart';
import '../../../appearance/widgets.dart';
import '../../../config/data.dart';
import '../../../config/types.dart';
import '../../../download/widgets.dart';
import '../../../gesture/widgets.dart';
import '../../../listing/widgets.dart';
import '../../../manage/providers.dart';
import '../../../network/widgets.dart';
import '../../../search/widgets.dart';
import '../../../viewer/widgets.dart';
import '../../widgets.dart';
import '../providers/providers.dart';
import '../types/edit_booru_config_id.dart';
import 'unsaved_alert_dialog.dart';

class CreateBooruConfigScaffold extends ConsumerWidget {
  const CreateBooruConfigScaffold({
    required this.initialTab,
    super.key,
    this.backgroundColor,
    this.authTab,
    this.searchTab,
    this.downloadTab,
    this.gestureTab,
    this.imageViewerTab,
    this.listingTab,
    this.layoutTab,
    this.networkTab,
    this.canSubmit,
    this.footer,
    this.version,
  });

  final Color? backgroundColor;

  final Widget? authTab;
  final Widget? searchTab;
  final Widget? downloadTab;
  final Widget? gestureTab;
  final Widget? imageViewerTab;
  final Widget? listingTab;
  final Widget? layoutTab;
  final Widget? networkTab;

  final String? initialTab;

  final Widget? footer;
  final Widget? version;

  final bool Function(BooruConfigData config)? canSubmit;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editId = ref.watch(editBooruConfigIdProvider);

    final tabMap = {
      CreateBooruConfigCategory.auth(context): ?authTab,
      CreateBooruConfigCategory.listing(context):
          listingTab ?? const DefaultBooruConfigListingView(),
      if (ref.watch(showPremiumFeatsProvider))
        CreateBooruConfigCategory.appearance(context):
            layoutTab ?? const DefaultBooruConfigLayoutView(),
      CreateBooruConfigCategory.download(context):
          downloadTab ?? const BooruConfigDownloadView(),
      CreateBooruConfigCategory.search(context):
          searchTab ?? const DefaultBooruConfigSearchView(),
      CreateBooruConfigCategory.gestures(context):
          gestureTab ?? const DefaultBooruConfigGesturesView(),
      CreateBooruConfigCategory.viewer(context):
          imageViewerTab ?? const BooruConfigViewerView(),
      CreateBooruConfigCategory.network(context):
          networkTab ?? const BooruConfigNetworkView(),
    };

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        titleSpacing: 0,
        title: SelectedBooruChip(
          booruType: editId.booruType,
          url: editId.url,
          version: version,
        ),
        actions: [
          CreateOrUpdateBooruConfigButton(canSubmit: canSubmit),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const BooruConfigPopScope(),
            const SizedBox(height: 8),
            const BooruConfigNameField(),
            const LocalNetworkNote(),
            Expanded(
              child: _TabControllerProvider(
                initialIndex: _findInitialIndexFromQuery(
                  initialTab,
                  tabMap,
                ),
                tabMap: tabMap,
                length: tabMap.length,
                animationDuration: Screen.of(context).size != ScreenSize.small
                    ? Duration.zero
                    : null,
                builder: (controller) => Column(
                  children: [
                    const SizedBox(height: 4),
                    TabBar(
                      controller: controller,
                      labelPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                      isScrollable: true,
                      tabs: [
                        for (final tab in tabMap.keys) Tab(text: tab.title),
                      ],
                    ),
                    Expanded(
                      child: Container(
                        constraints: const BoxConstraints(
                          maxWidth: 700,
                        ),
                        // Settings scrolled up out of view would otherwise
                        // sort in among the tabs above them.
                        child: KurumiFocusPane(
                          child: TabBarView(
                            controller: controller,
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              for (final tab in tabMap.values) tab,
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (editId.isNew)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        child: Column(
                          children: [
                            Text(
                              context.t.booru.new_profile_leave_as_empty_tips,
                              style: Kurumi.themeOf(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    color: Kurumi.themeOf(
                                      context,
                                    ).colorScheme.hintColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ?footer,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CreateBooruConfigScope extends ConsumerWidget {
  const CreateBooruConfigScope({
    required this.config,
    required this.child,
    required this.id,
    super.key,
  });

  final EditBooruConfigId id;
  final BooruConfig config;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ProviderScope(
      overrides: [
        editBooruConfigIdProvider.overrideWithValue(id),
        initialBooruConfigProvider.overrideWithValue(config),
      ],
      child: child,
    );
  }
}

class CreateBooruConfigCategory extends Equatable {
  const CreateBooruConfigCategory({
    required this.id,
    required this.name,
    required this.title,
  });

  CreateBooruConfigCategory.auth(BuildContext context)
    : title = context.t.booru.authentication.title,
      name = 'config/auth',
      id = 'auth';

  CreateBooruConfigCategory.listing(BuildContext context)
    : title = context.t.booru.listing.title,
      name = 'config/listing',
      id = 'listing';

  CreateBooruConfigCategory.download(BuildContext context)
    : title = context.t.booru.downloads.title,
      name = 'config/download',
      id = 'download';

  CreateBooruConfigCategory.search(BuildContext context)
    : title = context.t.booru.search.title,
      name = 'config/search',
      id = 'search';

  CreateBooruConfigCategory.gestures(BuildContext context)
    : title = context.t.booru.gestures.title,
      name = 'config/gestures',
      id = 'gestures';

  CreateBooruConfigCategory.viewer(BuildContext context)
    : title = context.t.settings.image_viewer.image_viewer,
      name = 'config/viewer',
      id = 'viewer';

  CreateBooruConfigCategory.network(BuildContext context)
    : title = context.t.booru.network.title,
      name = 'config/network',
      id = 'network';

  CreateBooruConfigCategory.appearance(BuildContext context)
    : title = context.t.booru.appearance.title,
      name = 'config/appearance',
      id = 'appearance';

  CreateBooruConfigCategory.misc(BuildContext context)
    : title = context.t.booru.misc,
      name = 'config/misc',
      id = 'misc';

  final String title;
  final String id;
  final String name;

  @override
  List<Object?> get props => [title, id];
}

int _findInitialIndexFromQuery(
  String? query,
  Map<CreateBooruConfigCategory, Widget> tabMap,
) {
  final q = query?.toLowerCase();

  if (q == null) {
    return 0;
  }

  final tabNames = tabMap.keys.toList();

  for (var i = 0; i < tabNames.length; i++) {
    final tabName = tabNames[i].id.toLowerCase();

    if (tabName.contains(q)) {
      return i;
    }
  }

  return 0;
}

class _TabControllerProvider extends ConsumerStatefulWidget {
  const _TabControllerProvider({
    required this.tabMap,
    required this.animationDuration,
    required this.length,
    required this.builder,
    this.initialIndex,
  });

  final Map<CreateBooruConfigCategory, Widget> tabMap;
  final Duration? animationDuration;
  final int length;
  final int? initialIndex;
  final Widget Function(TabController controller) builder;

  @override
  ConsumerState<_TabControllerProvider> createState() =>
      _TabControllerProviderState();
}

class _TabControllerProviderState extends ConsumerState<_TabControllerProvider>
    with SingleTickerProviderStateMixin {
  late final _controller = TabController(
    length: widget.length,
    vsync: this,
    animationDuration: widget.animationDuration,
    initialIndex: widget.initialIndex ?? 0,
  );

  int? _lastIndex;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTabChanged);

    _onTabChanged();
  }

  void _onTabChanged() {
    if (_lastIndex != _controller.index) {
      _lastIndex = _controller.index;

      final item = widget.tabMap.keys.elementAtOrNull(_controller.index);

      if (item != null) {
        ref
            .read(analyticsProvider)
            .whenData(
              (a) => a?.logScreenView(item.name),
            );
      }
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onTabChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(_controller);
  }
}

class SelectedBooruChip extends StatelessWidget {
  const SelectedBooruChip({
    required this.booruType,
    required this.url,
    this.version,
    super.key,
  });

  final BooruType booruType;
  final Widget? version;
  final String url;

  @override
  Widget build(BuildContext context) {
    final source = PostSource.from(url);

    return ListTile(
      minVerticalPadding: 0,
      horizontalTitleGap: 12,
      contentPadding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      leading: ConfigAwareWebsiteLogo.fromBooruType(booruType, url),
      title: Text(
        source.whenWeb(
          (source) => source.uri.host,
          () => url,
        ),
        style: Kurumi.themeOf(context).textTheme.titleLarge,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Row(
        children: [
          Flexible(
            child: Text(
              context.t.booru.using_status(booru: booruType.displayName),
            ),
          ),
          ?version,
        ],
      ),
    );
  }
}

class BooruConfigPopScope extends ConsumerWidget {
  const BooruConfigPopScope({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initialData = ref
        .watch(initialBooruConfigProvider)
        .toBooruConfigData();
    final editId = ref.watch(editBooruConfigIdProvider);
    final configData = ref.watch(
      editBooruConfigProvider(editId),
    );
    final notifier = ref.watch(booruConfigProvider.notifier);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        if (configData == initialData) {
          Navigator.of(context).pop();
        } else {
          showDialog(
            context: context,
            builder: (_) => UnsavedAlertDialog(
              onSave: () {
                notifier.addOrUpdate(
                  id: editId,
                  newConfig: configData,
                );
                Navigator.of(context).pop();
              },
              onDiscard: () {
                Navigator.of(context).pop();
              },
            ),
          );
        }
      },
      child: const SizedBox.shrink(),
    );
  }
}
