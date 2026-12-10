// Package imports:
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../core/boorus/defaults/types.dart';
import '../../core/comments/types.dart';
import '../../core/configs/config/types.dart';
import '../../core/configs/create/create.dart';
import '../../core/downloads/filename/types.dart';
import '../../core/posts/favorites/types.dart';
import '../../core/posts/post/providers.dart';
import '../../core/posts/post/types.dart';
import '../../core/search/queries/types.dart';
import '../../core/tags/autocompletes/types.dart';
import '../../core/tags/tag/types.dart';
import 'client_provider.dart';
import 'comments/providers.dart';
import 'favorites/providers.dart';
import 'posts/providers.dart';
import 'tags/providers.dart';

const kEshuushuuCustomDownloadFileNameFormat = '{id}.{extension}';

class EshuushuuRepository extends BooruRepositoryDefault {
  const EshuushuuRepository({required this.ref});

  @override
  final Ref ref;

  @override
  PostRepository<Post> post(BooruConfigSearch config) {
    return ref.read(eshuushuuPostRepoProvider(config));
  }

  @override
  AutocompleteRepository autocomplete(BooruConfigAuth config) {
    return ref.watch(eshuushuuAutoCompleteRepoProvider(config));
  }

  @override
  BooruSiteValidator? siteValidator(BooruConfigAuth config) {
    return null;
  }

  @override
  PostLinkGenerator<Post> postLinkGenerator(BooruConfigAuth config) {
    return ImagePostLinkGenerator(baseUrl: config.url);
  }

  @override
  DownloadFilenameGenerator<Post> downloadFilenameBuilder(
    BooruConfigAuth config,
  ) {
    return DownloadFileNameBuilder<Post>(
      defaultFileNameFormat: kEshuushuuCustomDownloadFileNameFormat,
      defaultBulkDownloadFileNameFormat: kEshuushuuCustomDownloadFileNameFormat,
      sampleData: [],
      tokenHandlers: [],
      hasMd5: false,
      hasRating: false,
    );
  }

  @override
  Dio dio(BooruConfigAuth config) {
    return ref.watch(eshuushuuDioProvider(config));
  }

  @override
  TagExtractor tagExtractor(BooruConfigAuth config) {
    return ref.watch(eshuushuuTagExtractorProvider(config));
  }

  @override
  CommentRepository comment(BooruConfigAuth config) {
    return ref.read(eshuushuuCommentRepoProvider(config));
  }

  @override
  FavoriteRepository favorite(BooruConfigAuth config) {
    return ref.read(eshuushuuFavoriteRepoProvider(config));
  }

  @override
  QueryLanguage queryLanguage([BooruConfigAuth? config]) =>
      const PlainTagQueryLanguage(operators: kDefaultTagOperators);
}
