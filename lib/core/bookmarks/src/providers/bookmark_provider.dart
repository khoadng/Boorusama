// Dart imports:
import 'dart:async';

// Package imports:
import 'package:cache_manager/cache_manager.dart';
import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../boorus/booru/types.dart';
import '../../../boorus/engine/providers.dart';
import '../../../configs/config/providers.dart';
import '../../../configs/config/types.dart';
import '../../../configs/network/providers.dart';
import '../../../ddos/handler/providers.dart';
import '../../../download_activity/activity.dart';
import '../../../downloads/downloader/providers.dart';
import '../../../downloads/downloader/types.dart';
import '../../../downloads/filename/types.dart';
import '../../../downloads/sidecar/types.dart';
import '../../../downloads/urls/types.dart';
import '../../../http/client/providers.dart';
import '../../../posts/post/providers.dart';
import '../../../posts/post/types.dart';
import '../../../router.dart';
import '../../../settings/providers.dart';
import '../data/bookmark_convert.dart';
import '../data/providers.dart';
import '../types/bookmark.dart';
import '../types/bookmark_repository.dart';

final bookmarkProvider = AsyncNotifierProvider<BookmarkNotifier, BookmarkState>(
  BookmarkNotifier.new,
  dependencies: [
    settingsProvider,
  ],
);

final bookmarkUrlResolverProvider = Provider.autoDispose
    .family<ImageUrlResolver, int?>((ref, booruId) {
      final booruType = intToBooruType(booruId);

      final registry = ref.watch(booruEngineRegistryProvider);

      final repo = registry.getRepository(booruType);

      return repo?.imageUrlResolver() ?? const DefaultImageUrlResolver();
    });

class BookmarkNotifier extends AsyncNotifier<BookmarkState> {
  BuildContext? get _navigationContext =>
      ref.read(appNavigationProvider).navigatorKey.currentContext;

  ImageCacheManager? get _cacheManager =>
      ref.read(bookmarkImageCacheManagerProvider);

  @override
  FutureOr<BookmarkState> build() async {
    final bookmarks = await (await bookmarkRepository)
        .getAllBookmarks(
          imageUrlResolver: (booruId) =>
              ref.read(bookmarkUrlResolverProvider(booruId)),
        )
        .run();

    return bookmarks.fold(
      (error) => const BookmarkState(bookmarks: ISet.empty()),
      (bookmarks) => BookmarkState(
        bookmarks: {
          for (final bookmark in bookmarks) bookmark.uniqueId,
        }.toISet(),
      ),
    );
  }

  Future<BookmarkRepository> get bookmarkRepository =>
      ref.read(bookmarkRepoProvider.future);

  Future<void> addBookmarks(
    BooruConfigAuth config,
    Iterable<Post> posts, {
    void Function(int count)? onSuccess,
    void Function()? onError,
  }) async {
    try {
      final booruId = config.booruIdHint;
      final currentState = await future;

      // filter out already bookmarked posts
      final filtered = posts.where(
        (post) => !currentState.isBookmarked(post, booruId),
      );

      await (await bookmarkRepository).addBookmarks(
        booruId,
        filtered,
        imageUrlResolver: (booruId) =>
            ref.read(bookmarkUrlResolverProvider(booruId)),
        postLinkGenerator: (booruId) =>
            ref.read(postLinkGeneratorProvider(config)),
      );
      onSuccess?.call(filtered.length);

      final ids = filtered
          .map((p) => BookmarkUniqueId.fromPost(p, booruId))
          .toISet();

      state = AsyncValue.data(
        currentState.copyWith(
          bookmarks: currentState.bookmarks.addAll(ids),
        ),
      );
    } catch (e) {
      onError?.call();
    }
  }

  Future<void> addBookmark(
    BooruConfigAuth config,
    Post post, {
    void Function()? onSuccess,
    void Function()? onError,
  }) async {
    try {
      final booruId = config.booruIdHint;
      final currentState = await future;

      // check if post is already bookmarked
      if (currentState.isBookmarked(post, booruId)) {
        return;
      }

      final bookmark = await (await bookmarkRepository).addBookmark(
        booruId,
        post,
        imageUrlResolver: (booruId) =>
            ref.read(bookmarkUrlResolverProvider(booruId)),
        postLinkGenerator: (booruId) =>
            ref.read(postLinkGeneratorProvider(config)),
      );
      onSuccess?.call();
      state = AsyncValue.data(
        currentState.copyWith(
          bookmarks: currentState.bookmarks.add(bookmark.uniqueId),
        ),
      );
    } catch (e) {
      onError?.call();
    }
  }

  Future<void> removeBookmarks(
    Iterable<Bookmark> bookmarks, {
    void Function()? onSuccess,
    void Function()? onError,
  }) async {
    try {
      await (await bookmarkRepository).removeBookmarks(bookmarks);
      // Clear all image variants for each bookmark
      if (_cacheManager case final cache?) {
        await Future.wait(
          bookmarks.expand(
            (b) => [
              cache.clearCache(
                cache.generateCacheKey(b.originalUrl),
              ),
              cache.clearCache(
                cache.generateCacheKey(b.sampleUrl),
              ),
              cache.clearCache(
                cache.generateCacheKey(b.thumbnailUrl),
              ),
            ],
          ),
        );
      }

      onSuccess?.call();
      final currentState = await future;
      state = AsyncValue.data(
        currentState.copyWith(
          bookmarks: currentState.bookmarks.difference(
            bookmarks.map((b) => b.uniqueId).toISet(),
          ),
        ),
      );
    } catch (e) {
      onError?.call();
    }
  }

  Future<void> restoreBookmarks(List<Bookmark> removed) async {
    final existing = (await future).bookmarks;
    final missing = removed
        .where((b) => !existing.contains(b.uniqueId))
        .toList();
    if (missing.isEmpty) return;
    await (await bookmarkRepository).addBookmarkWithBookmarks(missing);
    final current = await future;
    state = AsyncValue.data(
      current.copyWith(
        bookmarks: current.bookmarks.addAll(
          missing.map((b) => b.uniqueId).toISet(),
        ),
      ),
    );
  }

  /// Each bookmark downloads with the profile of the site it came from, so it
  /// lands in that profile's folder. [auth] and [download] cover bookmarks
  /// whose site has no profile.
  Future<void> downloadBookmarks(
    BooruConfigAuth auth,
    BooruConfigDownload download,
    List<Bookmark> bookmarks,
  ) async {
    final settings = ref.read(settingsProvider);
    final networkConstraint = await resolveDownloadNetworkConstraint(
      ref,
      settings.downloadNetworkPolicy,
    );
    if (networkConstraint == null) return;

    final downloader = ref.read(downloadServiceProvider);

    final fileNameBuilder = fallbackFileNameBuilder;

    final tasks = bookmarks.map(
      (bookmark) async {
        final (auth: bookmarkAuth, download: bookmarkDownload) = switch (ref
            .read(
              firstMatchingConfigBySourceUrlProvider((
                bookmark.booruId,
                bookmark.sourceUrl,
              )),
            )) {
          final config? => (auth: config.auth, download: config.download),
          null => (auth: auth, download: download),
        };
        final headers = ref.read(httpHeadersProvider(bookmarkAuth));
        final post = bookmark.toPost();
        final booru = intToBooruType(bookmark.booruId);
        // Anime Pictures only stores a preview in the bookmarked post.
        final media = ResolvedDownloadMedia.fromPost(
          post,
          DownloadUrlData.urlOnly(
            bookmark.originalUrl,
            quality: booru == BooruType.animePictures ? 'sample' : 'original',
          ),
          booru: booru,
        );
        final fileName = await fileNameBuilder.generate(
          settings,
          bookmarkDownload,
          post,
          media: media,
        );

        final request = ref
            .read(networkSettingsProvider(bookmarkAuth))
            .resolveMedia(media.url, headers: headers);
        final bypassHeaders = request.overridden
            ? await ref.read(bypassDdosHeadersProvider(request.url).future)
            : const <String, String>{};
        final result = await downloader.download(
          DownloadOptions.fromSettings(
            settings,
            config: bookmarkDownload,
            sidecar: settings.downloadSidecarFormat == SidecarFormat.off
                ? null
                : SidecarSnapshot.fromPost(
                    post,
                    format: settings.downloadSidecarFormat,
                    media: media,
                    site: bookmark.sourceUrl,
                    urls: [?bookmark.realSourceUrl],
                  ),
            url: request.url,
            metadata: DownloaderMetadata(
              mediaHostOverridden: request.overridden,
              thumbnailUrl: bookmark.thumbnailUrl,
              fileSize: media.fileSize,
              isVideo: media.isVideo,
              siteUrl: bookmark.sourceUrl,
              group: null,
            ),
            filename: fileName,
            headers: {...request.headers, ...bypassHeaders},
            networkConstraint: networkConstraint,
          ),
        );
        return (
          result: result,
          fileName: fileName,
          thumbnailUrl: bookmark.thumbnailUrl,
        );
      },
    ).toList();

    final results = await Future.wait(tasks);

    for (final outcome in results) {
      ref
          .read(immediateDownloadActivitiesProvider.notifier)
          .recordImmediateOutcome(
            outcome.result,
            label: outcome.fileName,
            thumbnailUrl: outcome.thumbnailUrl,
          );
    }

    final failures = results
        .map((outcome) => outcome.result)
        .whereType<DownloadFailure>()
        .toList();

    if (failures.isNotEmpty) {
      final context = _navigationContext;

      final uniqueErrors = failures
          .map((e) => e.error.getErrorMessage())
          .toSet()
          .take(3)
          .join('\n');

      if (context != null && context.mounted) {
        Kurumi.showErrorToast(
          context,
          'Download failed:\n$uniqueErrors',
          duration: const Duration(seconds: 5),
        );
      }
    }
  }
}

extension BookmarkCubitToastX on BookmarkNotifier {
  Future<void> addBookmarkWithToast(
    BooruConfigAuth config,
    Post post,
  ) async {
    final context = _navigationContext;

    if (context == null || !context.mounted) {
      return;
    }

    await addBookmark(
      config,
      post,
      onSuccess: () =>
          Kurumi.showSuccessToast(context, context.t.bookmark.added),
      onError: () =>
          Kurumi.showErrorToast(context, context.t.bookmark.failed_to_add),
    );
  }

  Future<void> addBookmarksWithToast(
    BooruConfigAuth config,
    String booruUrl,
    Iterable<Post> posts,
  ) async {
    final context = _navigationContext;

    if (context == null || !context.mounted) {
      return;
    }

    await addBookmarks(
      config,
      posts,
      onSuccess: (count) => Kurumi.showSuccessToast(
        context,
        context.t.bookmark.many_added.replaceAll('{0}', '$count'),
      ),
      onError: () =>
          Kurumi.showErrorToast(context, context.t.bookmark.failed_to_add_many),
    );
  }

  Future<void> removeBookmarkWithToast(
    BookmarkUniqueId bookmarkId, {
    void Function()? onSuccess,
  }) async {
    final context = _navigationContext;

    if (context == null || !context.mounted) {
      return;
    }

    final bookmarks = await (await bookmarkRepository).getAllBookmarksOrEmpty(
      imageUrlResolver: (booruId) =>
          ref.read(bookmarkUrlResolverProvider(booruId)),
    );
    if (!context.mounted) return;
    final bookmark = bookmarks.firstWhereOrNull(
      (b) => b.uniqueId == bookmarkId,
    );
    if (bookmark == null) {
      Kurumi.showErrorToast(context, context.t.bookmark.failed_to_remove);
      return;
    }
    await removeWithUndo(context, [bookmark], onSuccess: onSuccess);
  }

  Future<void> removeWithUndo(
    BuildContext context,
    List<Bookmark> removed, {
    void Function()? onSuccess,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final t = context.t;
    final colors = Theme.of(context).colorScheme;
    await removeBookmarks(
      removed,
      onSuccess: () {
        onSuccess?.call();
        if (!messenger.mounted) return;
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              persist: false,
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 4, 12, kToolbarHeight + 16),
              backgroundColor: colors.inverseSurface,
              content: Text(
                removed.length == 1
                    ? t.bookmark.removed
                    : t.bookmark.removed_many(count: removed.length),
                style: TextStyle(color: colors.onInverseSurface),
              ),
              action: SnackBarAction(
                label: t.favorite_tags.undo,
                textColor: colors.onInverseSurface,
                onPressed: () async {
                  try {
                    await restoreBookmarks(removed);
                  } catch (_) {
                    if (messenger.mounted) {
                      messenger.showSnackBar(
                        SnackBar(content: Text(t.bookmark.failed_to_add_many)),
                      );
                    }
                  }
                },
              ),
            ),
          );
      },
      onError: () {
        if (messenger.mounted) {
          messenger.showSnackBar(
            SnackBar(content: Text(t.bookmark.failed_to_remove)),
          );
        }
      },
    );
  }
}

class BookmarkState extends Equatable {
  const BookmarkState({
    required this.bookmarks,
    this.error = '',
  });
  final ISet<BookmarkUniqueId> bookmarks;
  final String error;

  BookmarkState copyWith({
    ISet<BookmarkUniqueId>? bookmarks,
    String? error,
  }) {
    return BookmarkState(
      bookmarks: bookmarks ?? this.bookmarks,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [bookmarks, error];
}

extension BookmarkStateX on BookmarkState {
  bool isBookmarked(Post post, int booruId) {
    return bookmarks.contains(BookmarkUniqueId.fromPost(post, booruId));
  }
}

extension BookmarkNotifierX on WidgetRef {
  BookmarkNotifier get bookmarks => read(bookmarkProvider.notifier);
}
