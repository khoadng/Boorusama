// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:i18n/i18n.dart';

// Project imports:
import '../../../../errors/types.dart';
import '../types/metatag_catalog.dart';

class TagLimitErrorTranslator implements AppErrorTranslator {
  const TagLimitErrorTranslator({
    required this.base,
    required this.catalog,
  });

  final AppErrorTranslator base;
  final MetatagCatalog catalog;

  static const _maxListed = 6;

  @override
  String translateAppError(BuildContext context, AppError error) =>
      base.translateAppError(context, error);

  @override
  String translateServerError(BuildContext context, ServerError error) {
    final message = base.translateServerError(context, error);

    return switch ((error.httpStatusCode, freeMetatagNames(catalog))) {
      (422, final names) when names.isNotEmpty =>
        '$message\n\n${context.t.search.errors.tag_limit_free_metatags(tags: names.map((e) => '$e:').join(', '))}',
      _ => message,
    };
  }
}

List<String> freeMetatagNames(MetatagCatalog catalog) {
  if (!catalog.hasTagLimit) return const [];

  final free = {for (final tag in catalog.freeMetatags) tag.name};

  return {
    ...catalog.defaults.where(free.contains),
    ...free,
  }.take(TagLimitErrorTranslator._maxListed).toList();
}
