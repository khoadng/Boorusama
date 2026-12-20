// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:sliver_masonry_grid/sliver_masonry_grid.dart';

// Project imports:
import '../../../../errors/types.dart';
import '../../../../widgets/widgets.dart';
import '../../../post/types.dart';
import '../../widgets.dart';
import '../types/image_list_type.dart';
import '../widgets/post_grid_controller.dart';
import 'raw_post_grid.dart';

class SliverPostGrid<T extends Post> extends StatelessWidget {
  const SliverPostGrid({
    required this.postController,
    required this.itemBuilder,
    required this.errorTranslator,
    super.key,
    this.padding,
    this.listType,
    this.spacing,
    this.aspectRatio,
    this.placeholderAspectRatio,
    this.borderRadius,
    this.postsPerPage,
    this.httpErrorActionBuilder,
    this.httpHandshakeErrorActionBuilder,
  });

  final PostGridController<T> postController;
  final EdgeInsetsGeometry? padding;
  final ImageListType? listType;
  final double? spacing;
  final double? aspectRatio;
  final double? placeholderAspectRatio;
  final BorderRadius? borderRadius;
  final int? postsPerPage;

  final IndexedWidgetBuilder itemBuilder;

  final Widget Function(BuildContext context, int httpStatusCode)?
  httpErrorActionBuilder;

  final Widget Function(BuildContext context, AppError error)?
  httpHandshakeErrorActionBuilder;

  final AppErrorTranslator errorTranslator;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding ?? EdgeInsets.zero,
      sliver: ValueListenableBuilder(
        valueListenable: postController.errors,
        builder: (_, error, _) {
          if (error != null) {
            final theme = Kurumi.themeOf(context);

            return SliverToBoxAdapter(
              child: switch (error) {
                final AppError e => ErrorBox(
                  errorMessage: errorTranslator.translateAppError(context, e),
                  onRetry: switch (e.type) {
                    AppErrorType.cannotReachServer ||
                    AppErrorType.loadDataFromServerFailed => _onErrorRetry,
                    AppErrorType.handshakeFailed ||
                    AppErrorType.certificateError => null,
                  },
                  altAction: switch (e.type) {
                    AppErrorType.handshakeFailed ||
                    AppErrorType.certificateError
                        when httpHandshakeErrorActionBuilder != null =>
                      httpHandshakeErrorActionBuilder!(context, e),
                    _ => null,
                  },
                ),
                final ServerError e => Column(
                  children: [
                    const SizedBox(height: 24),
                    Text(
                      e.httpStatusCode.toString(),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                      ),
                      child: Text(
                        errorTranslator.translateServerError(context, e),
                      ),
                    ),
                    if (httpErrorActionBuilder != null &&
                        e.httpStatusCode != null)
                      httpErrorActionBuilder!(context, e.httpStatusCode!),
                    Container(
                      padding: EdgeInsets.symmetric(
                        vertical: e.isServerError ? 4 : 24,
                      ),
                      child: ServerErrorBodyView(message: e.message),
                    ),
                    if (e.isServerError)
                      FilledButton(
                        onPressed: _onErrorRetry,
                        child: Text(context.t.generic.action.retry),
                      ),
                  ],
                ),
                final UnknownError e => ErrorBox(
                  errorMessage: e.error.toString(),
                ),
              },
            );
          }

          return ValueListenableBuilder(
            valueListenable: postController.refreshingNotifier,
            builder: (_, refreshing, _) {
              return refreshing
                  ? SliverPostGridPlaceHolder(
                      padding: padding,
                      listType: listType,
                      spacing: spacing,
                      aspectRatio: aspectRatio,
                      placeholderAspectRatio: placeholderAspectRatio,
                      borderRadius: borderRadius,
                      postsPerPage: postsPerPage,
                    )
                  : _buildGrid(context);
            },
          );
        },
      ),
    );
  }

  void _onErrorRetry() => postController.refresh();

  Widget _buildGrid(BuildContext context) {
    final constraints = PostGridConstraints.of(context);

    return SliverPadding(
      padding: const EdgeInsets.only(
        top: 8,
      ),
      sliver: ValueListenableBuilder(
        valueListenable: postController.itemsNotifier,
        builder: (_, data, _) {
          final crossAxisCount = constraints?.crossAxisCount ?? 3;
          final imageListType = listType ?? ImageListType.standard;

          return data.isNotEmpty
              ? switch (imageListType) {
                  ImageListType.masonry => SliverMasonryGrid.count(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: spacing ?? 4,
                    crossAxisSpacing: spacing ?? 4,
                    childCount: data.length,
                    itemBuilder: itemBuilder,
                  ),
                  _ => SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      childAspectRatio: aspectRatio ?? 1,
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: spacing ?? 4,
                      crossAxisSpacing: spacing ?? 4,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      itemBuilder,
                      childCount: data.length,
                    ),
                  ),
                }
              : SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 48),
                    child: ValueListenableBuilder(
                      valueListenable: postController.visibleHiddenTags,
                      builder: (context, tags, _) {
                        final active = tags.where(
                          (tag) => tag.active && tag.count > 0,
                        );
                        final ids = {
                          for (final tag in active)
                            ...?postController.tagCounts.value[tag.name],
                        };
                        if (ids.isEmpty || ids.length != postController.total) {
                          return const NoDataBox();
                        }
                        final t = context.t.blacklisted_tags;
                        return NoDataBox(
                          message: active.length == 1
                              ? t.hidden_by(
                                  count: ids.length,
                                  tag: active.single.name,
                                )
                              : t.hidden_all(count: ids.length),
                        );
                      },
                    ),
                  ),
                );
        },
      ),
    );
  }
}

String? translateServerError(BuildContext context, ServerError error) =>
    switch (error) {
      final ServerError e => switch (e.httpStatusCode) {
        null => null,
        401 => context.t.search.errors.forbidden,
        403 => context.t.search.errors.access_denied,
        429 => context.t.search.errors.rate_limited,
        >= 500 => context.t.search.errors.down,
        _ => null,
      },
    };
