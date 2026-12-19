// Dart imports:
import 'dart:math';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../../downloads/downloader/providers.dart';
import '../../../../downloads/downloader/types.dart';
import '../../../../downloads/urls/providers.dart';
import '../../../post/types.dart';

class DownloadPostButton extends ConsumerStatefulWidget {
  const DownloadPostButton({
    required this.post,
    super.key,
    this.small = false,
  });

  final Post post;
  final bool small;

  @override
  ConsumerState<DownloadPostButton> createState() => _DownloadPostButtonState();
}

class _DownloadPostButtonState extends ConsumerState<DownloadPostButton> {
  final _controller = AnchorController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final params = ref.watch(
      downloadNotifierParamsProvider((
        ref.watchConfigAuth,
        ref.watchConfigDownload,
      )),
    );
    final notifier = ref.watch(downloadNotifierProvider(params).notifier);
    final qualities = context.t.settings.download.qualities;
    final downloadSources = ref.watch(
      downloadSourceProvider(
        ref.watchConfigAuth,
      ),
    );

    final iconColor = IconTheme.of(context).color ?? Colors.white;
    final sources = downloadSources?.getDownloadSources(context, widget.post);
    final hasSources = sources?.isNotEmpty ?? false;
    final hasMenu = hasSources || widget.post.hasPages;

    return _PopupMenuButton(
      enable: hasMenu,
      showHeader: hasSources,
      controller: _controller,
      items: [
        ...?sources?.map(
          (source) => KurumiPopupMenuItem(
            title: Text(source.name),
            onTap: () => notifier.download(widget.post, source: source),
          ),
        ),
        if (widget.post.hasPages)
          KurumiPopupMenuItem(
            title: Text(
              [
                context.t.post.detail.pages.download_all(
                  n: widget.post.pageCount,
                ),
                switch (params.settings.downloadQuality) {
                  DownloadQuality.original => qualities.original,
                  DownloadQuality.sample => qualities.sample,
                  DownloadQuality.preview => qualities.preview,
                },
              ].join(' · '),
            ),
            onTap: () async {
              for (final page in widget.post.allPages) {
                await notifier.download(page);
              }
            },
          ),
      ],
      child: _downloadControls(
        context,
        hasMenu,
        iconColor,
        () => notifier.download(widget.post),
      ),
    );
  }

  Widget _downloadControls(
    BuildContext context,
    bool hasMenu,
    Color color,
    VoidCallback downloadPost,
  ) {
    final download = KurumiTooltip(
      message: context.t.download.download,
      child: IconButton(
        padding: EdgeInsets.zero,
        onPressed: downloadPost,
        onLongPress: hasMenu ? _controller.show : null,
        icon: KurumiIcon(
          KurumiIcons.download,
          size: widget.small ? 18 : 24,
          color: color,
        ),
      ),
    );
    if (!hasMenu) return download;

    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox(
        width: widget.small ? 48 : 72,
        child: Row(
          children: [
            Expanded(flex: 3, child: download),
            Expanded(
              flex: 2,
              child: IconButton(
                tooltip: context.t.settings.download.quality,
                onPressed: _controller.show,
                padding: EdgeInsets.zero,
                icon: KurumiIcon(
                  KurumiIcons.chevronDown,
                  size: 18,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PopupMenuButton extends ConsumerWidget {
  const _PopupMenuButton({
    required this.items,
    required this.controller,
    required this.enable,
    required this.showHeader,
    required this.child,
  });

  final List<Widget> items;
  final bool showHeader;
  final Widget child;
  final AnchorController controller;
  final bool enable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!enable) {
      return child;
    }

    return KurumiAnchor(
      controller: controller,
      overlayBuilder: (context) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showHeader) ...[
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  context.t.settings.download.quality,
                ),
              ),
              const SizedBox(
                width: 200,
                child: Divider(),
              ),
            ],
            Container(
              constraints: BoxConstraints(
                maxWidth: min(MediaQuery.widthOf(context), 200),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: items,
              ),
            ),
          ],
        ),
      ),
      child: child,
    );
  }
}
