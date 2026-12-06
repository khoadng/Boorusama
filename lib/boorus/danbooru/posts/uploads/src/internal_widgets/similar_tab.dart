// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../../core/configs/config/providers.dart';
import '../../../../../../core/images/booru_image.dart';
import '../../../post/providers.dart';
import '../../../post/types.dart';
import '../providers/providers.dart';
import '../providers/upload_provider.dart';
import '../types/danbooru_upload_post.dart';
import '../types/utils.dart';

class TagEditUploadSimilar extends ConsumerWidget {
  const TagEditUploadSimilar({
    super.key,
    required this.post,
  });

  final DanbooruUploadPost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigAuth;
    final uploadNotifier = ref.watch(
      danbooruUploadNotifierProvider(config).notifier,
    );

    return CustomScrollView(
      slivers: [
        const SliverSizedBox(height: 16),
        SliverToBoxAdapter(
          child: KurumiTextFormField(
            autocorrect: false,
            onChanged: (value) {
              uploadNotifier.updateParentId(value);
            },
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Parent ID',
            ),
          ),
        ),
        const SliverSizedBox(height: 16),
        ref
            .watch(danbooruIqdbResultProvider(post.mediaAssetId))
            .maybeWhen(
              data: (results) {
                return results.isNotEmpty
                    ? SliverGrid.builder(
                        itemCount: results.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: 0.8,
                            ),
                        itemBuilder: (context, index) {
                          final post = results[index].post != null
                              ? postDtoToPostNoMetadata(results[index].post!)
                              : DanbooruPost.empty();

                          final similar = results[index].score ?? 0;

                          return Column(
                            children: [
                              Expanded(
                                child: BooruImage(
                                  config: ref.watchConfigAuth,
                                  fit: BoxFit.contain,
                                  imageUrl: post.url720x720,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(4),
                                child: Text(
                                  buildDetailsText(post),
                                  style: Kurumi.themeOf(
                                    context,
                                  ).textTheme.bodySmall,
                                ),
                              ),
                              // xx% similar
                              Text(
                                '${similar.toInt()}% Similar',
                                style: Kurumi.themeOf(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Kurumi.themeOf(
                                        context,
                                      ).colorScheme.hintColor,
                                    ),
                              ),
                            ],
                          );
                        },
                      )
                    : SliverToBoxAdapter(
                        child: Center(
                          child: Text(
                            'No similar images found',
                            style: Kurumi.themeOf(
                              context,
                            ).textTheme.titleMedium,
                          ),
                        ),
                      );
              },
              orElse: () => const SliverSizedBox.shrink(),
            ),
      ],
    );
  }
}
