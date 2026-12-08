// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../configs/config/types.dart';
import '../../../../http/client/providers.dart';
import '../../../details_pageview/widgets.dart';
import '../../../listing/providers.dart';
import '../../../media_preload/providers.dart';
import '../../../media_preload/types.dart';
import '../../../post/types.dart';
import '../types/post_details.dart';
import '../types/preload_sequence.dart';
import 'post_details_controller.dart';
import 'post_details_page_view_scope.dart';

class PostDetailsImagePreloader<T extends Post> extends ConsumerStatefulWidget {
  const PostDetailsImagePreloader({
    required this.child,
    required this.authConfig,
    required this.posts,
    required this.imageUrlBuilder,
    super.key,
  });

  final BooruConfigAuth authConfig;
  final List<T> posts;
  final Widget child;
  final String Function(T post) imageUrlBuilder;

  @override
  ConsumerState<PostDetailsImagePreloader<T>> createState() =>
      _PostDetailsImagePreloaderState<T>();
}

class _PostDetailsImagePreloaderState<T extends Post>
    extends ConsumerState<PostDetailsImagePreloader<T>> {
  PreloadManager? _preloadManager;

  PostDetailsPageViewController? _pageViewController;
  PostDetailsController<T>? _detailsController;

  final _position = PreloadPosition();
  final _directionHistory = DirectionHistory();

  PostDetailsPageViewController get _controller {
    return _pageViewController ??= PostDetailsPageViewScope.of(context);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_pageViewController == null) {
      final controller = _controller;
      final dio = ref.read(dioForWidgetProvider(widget.authConfig));

      _preloadManager = ref.read(
        preloadManagerProvider((
          dio: dio,
          authConfig: widget.authConfig,
        )),
      );

      _detailsController = PostDetails.maybeOf<T>(context)?.controller;

      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        if (!mounted) return;
        final sequence = _sequenceAt(controller.initialPage);
        _moveTo(controller.initialPage, sequence);
        _preload(sequence);
      });

      controller.currentPage.addListener(_onChanged);
      _detailsController?.selectedPages.addListener(_onChanged);
    }
  }

  int _selectedPageOf(T post) => _detailsController?.selectedPageOf(post) ?? 0;

  PreloadSequence<T> _sequenceAt(int postIndex) => PreloadSequence.around(
    posts: widget.posts,
    postIndex: postIndex,
    selectedPageOf: _selectedPageOf,
  );

  ({int? previous, int current}) _moveTo(
    int postIndex,
    PreloadSequence<T> sequence,
  ) => _position.moveTo(
    post: postIndex,
    image: sequence.currentIndex - postIndex,
  );

  void _onChanged() {
    if (!mounted) return;
    final postIndex = _controller.page;
    final sequence = _sequenceAt(postIndex);
    final position = _moveTo(postIndex, sequence);
    _directionHistory.addDirection(position.current, position.previous);
    _preload(sequence);
  }

  void _preload(PreloadSequence<T> sequence) {
    if (!mounted) return;

    final gridThumbnailUrlBuilder = ref.read(
      gridThumbnailUrlGeneratorProvider(widget.authConfig),
    );

    final settings = ref.read(
      gridThumbnailSettingsProvider(widget.authConfig),
    );

    _preloadManager?.preloadWithStrategy(
      strategy: DirectionBasedPreloadStrategy(
        directionHistory: _directionHistory,
      ),
      currentPage: sequence.currentIndex,
      itemCount: sequence.length,
      mediaBuilder: (index) => switch (sequence.itemAt(index)) {
        // Treat video as image for now, it will be changed when video preload is implemented
        final post when post.isVideo => ImageMedia.fromUrl(
          post.videoThumbnailUrl,
          estimatedSizeBytes: post.fileSize,
        ),
        final post when post.originalImageUrl == widget.imageUrlBuilder(post) =>
          ImageMedia.fromUrl(
            gridThumbnailUrlBuilder.resolve(post, settings: settings).url,
            estimatedSizeBytes: post.fileSize,
          ),
        final post => ImageMedia(
          thumbnailUrl: gridThumbnailUrlBuilder
              .resolve(post, settings: settings)
              .url,
          originalUrl: widget.imageUrlBuilder(post),
          estimatedSizeBytes: post.fileSize,
        ),
      },
    );
  }

  @override
  void dispose() {
    _controller.currentPage.removeListener(_onChanged);
    _detailsController?.selectedPages.removeListener(_onChanged);
    _preloadManager?.cancelAll();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
