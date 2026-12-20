// Dart imports:
import 'dart:async';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../data/providers.dart';
import '../types/blacklisted_tag.dart';
import '../types/blacklisted_tag_repository.dart';

final globalBlacklistedTagsProvider =
    AsyncNotifierProvider<GlobalBlacklistedTagsNotifier, IList<BlacklistedTag>>(
      GlobalBlacklistedTagsNotifier.new,
    );

class GlobalBlacklistedTagsNotifier
    extends AsyncNotifier<IList<BlacklistedTag>> {
  @override
  FutureOr<IList<BlacklistedTag>> build() async {
    final repo = await futureRepo;
    final tags = await repo.getBlacklist();

    return tags.lock;
  }

  Future<GlobalBlacklistedTagRepository> get futureRepo =>
      ref.read(globalBlacklistedTagRepoProvider.future);

  Future<void> addTag(
    String tag, {
    void Function(BlacklistedTag)? onSuccess,
    void Function()? onError,
  }) async {
    try {
      final repo = await futureRepo;
      final newTag = await repo.addTag(tag);

      // If tag already exists, do nothing
      if (newTag == null) return;

      state = AsyncValue.data((await future).add(newTag));

      onSuccess?.call(newTag);
    } catch (e) {
      onError?.call();
    }
  }

  Future<void> addTagString(
    String tagString, {
    void Function(List<BlacklistedTag> tags)? onSuccess,
    void Function()? onError,
  }) async {
    try {
      final tags = sanitizeBlacklistTagString(tagString);

      if (tags == null) {
        onError?.call();
        return;
      }

      final newTags = <BlacklistedTag>[];

      final repo = await futureRepo;

      for (final tag in tags) {
        final newTag = await repo.addTag(tag);
        if (newTag != null) newTags.add(newTag);
      }

      state = AsyncValue.data((await future).addAll(newTags));

      onSuccess?.call(newTags);
    } catch (e) {
      onError?.call();
    }
  }

  Future<void> removeTag(
    BlacklistedTag tag, {
    void Function()? onSuccess,
    void Function()? onError,
  }) async {
    try {
      final repo = await futureRepo;
      await repo.removeTag(tag.id);

      state = AsyncValue.data((await future).remove(tag));

      onSuccess?.call();
    } catch (e) {
      onError?.call();
    }
  }

  Future<void> _undoAddition(BlacklistedTag added) async {
    if ((await future).contains(added)) await removeTag(added);
  }

  Future<void> updateTag({
    required BlacklistedTag oldTag,
    required String newTag,
    void Function()? onSuccess,
    void Function()? onError,
  }) async {
    try {
      final repo = await futureRepo;
      final updatedTag = await repo.updateTag(oldTag.id, newTag);

      state = AsyncValue.data(
        (await future).remove(oldTag).add(updatedTag),
      );

      onSuccess?.call();
    } catch (e) {
      onError?.call();
    }
  }
}

extension GlobalBlacklistedTagsNotifierX on GlobalBlacklistedTagsNotifier {
  Future<void> addTagWithToast(BuildContext context, String tag) async {
    final messenger = ScaffoldMessenger.of(context);
    final colors = Theme.of(context).colorScheme;
    final t = context.t;
    await addTag(
      tag,
      onSuccess: (added) {
        if (!messenger.mounted) return;
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              persist: false,
              behavior: SnackBarBehavior.floating,
              backgroundColor: colors.inverseSurface,
              content: Text(
                t.blacklisted_tags.added_global(tag: tag),
                style: TextStyle(color: colors.onInverseSurface),
              ),
              action: SnackBarAction(
                label: t.favorite_tags.undo,
                textColor: colors.onInverseSurface,
                onPressed: () => _undoAddition(added),
              ),
            ),
          );
      },
      onError: () {
        if (context.mounted) {
          Kurumi.showErrorToast(context, 'Failed to add tag');
        }
      },
    );
  }

  Future<void> addTagStringWithToast(
    BuildContext context,
    String tagString,
  ) async {
    await addTagString(
      tagString,
      onSuccess: (tags) =>
          Kurumi.showSuccessToast(context, '${tags.length} tags added'),
      onError: () => Kurumi.showErrorToast(context, 'Failed to add tags'),
    );
  }

  Future<void> removeTagWithToast(
    BuildContext context,
    BlacklistedTag tag,
  ) async {
    await removeTag(
      tag,
      onSuccess: () => Kurumi.showSuccessToast(context, 'Tag removed'),
      onError: () => Kurumi.showErrorToast(context, 'Failed to remove tag'),
    );
  }
}
