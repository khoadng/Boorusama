// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';

// Project imports:
import '../../../../../../core/comments/widgets.dart';
import '../../../../../../core/configs/config/providers.dart';
import '../../../comment/providers.dart';

class CommentCreatePage extends ConsumerWidget {
  const CommentCreatePage({
    required this.postId,
    super.key,
    this.initialContent,
  });

  final int postId;
  final String? initialContent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigAuth;

    return CommentEditorPage(
      initialContent: initialContent,
      submitIcon: KurumiIcons.send.data,
      onSubmit: (content) => ref
          .read(danbooruCommentsProvider(config).notifier)
          .send(
            postId: postId,
            content: content,
          ),
    );
  }
}
