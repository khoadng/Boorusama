// Package imports:
import 'package:booru_clients/hydrus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:i18n/i18n.dart';

// Project imports:
import 'package:boorusama/boorus/danbooru/tags/edit/src/views/tag_edit_favorite_view.dart';
import 'package:boorusama/boorus/hydrus/client_provider.dart';
import 'package:boorusama/boorus/hydrus/posts/providers.dart';
import 'package:boorusama/boorus/hydrus/search/types.dart';
import 'package:boorusama/core/configs/config/types.dart';
import 'package:boorusama/core/posts/post/types.dart';
import 'package:boorusama/core/search/options/types.dart';
import 'package:boorusama/core/search/queries/types.dart';
import 'package:boorusama/core/search/saved/types.dart';
import 'package:boorusama/core/search/search/src/widgets/search_controller.dart';
import 'package:boorusama/core/search/selected_tags/selected_tag_controller.dart';

void main() {
  test(
    'site keys separate endpoints and exclude credentials and parameters',
    () {
      expect(searchSiteOf('https://user:pass@HOST:443/?secret=x#y'), 'host');
      expect(searchSiteOf('https://host:8443/a/../b/'), 'host:8443/b');
      expect(searchSiteOf('http://host:80/a/'), 'http://host/a');
      expect(searchSiteOf('http://[::1]:45869/'), 'http://[::1]:45869');
      expect(searchSiteOf('host:45869/'), 'host:45869');
      expect(searchSiteOf(''), isEmpty);
    },
  );

  test('paging and live options use only the submitted terms and options', () {
    final tags = SelectedTagController();
    final options = SearchOptionsController();
    final controller = SearchPageController(
      tagsController: tags,
      optionsController: options,
      textMatchers: null,
    );
    addTearDown(controller.dispose);
    addTearDown(tags.dispose);
    addTearDown(options.dispose);
    var refreshes = 0;
    options.onLiveChange = () => refreshes++;
    controller.skipToResultWithTag('public');
    controller.tapFavorite(
      ['private'],
      const SearchOptionValues({'files': 'draft'}),
    );
    expect(controller.submitted.tagSet.list, ['public']);
    expect(controller.submitted.options, SearchOptionValues.empty);
    expect(refreshes, 0);
    options.set('sort', '8');
    expect(refreshes, 1);
    expect(controller.submitted.tagSet.list, ['public']);
    expect(
      controller.submitted.options,
      const SearchOptionValues({'sort': '8'}),
    );
    controller.search();
    tags.clear();
    expect(controller.submitted.tagSet.list, ['public', 'private']);
    expect(controller.submitted.options.get('files'), 'draft');
    expect(controller.submitted.options.get('sort'), '8');
  });

  test(
    'the Hydrus repository only sends search terms to a verified file domain',
    () async {
      final requests = <RequestOptions>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: options.path == '/get_services'
                    ? {
                        'services': {
                          'local': {'name': 'Pictures', 'type': 2},
                          'tag-service': {'name': 'Tags', 'type': 5},
                        },
                      }
                    : {'file_ids': <int>[]},
              ),
            );
          },
        ),
      );
      final client = HydrusClient(
        baseUrl: dio.options.baseUrl,
        apiKey: '',
        dio: dio,
      );
      final config = BooruConfigSearch.fromConfig(BooruConfig.empty);
      final container = ProviderContainer(
        overrides: [
          hydrusClientProvider(config.auth).overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);
      final repo = container.read(hydrusPostRepoProvider(config));
      Future<bool> search(String domain) async {
        final result = await repo
            .getPosts(
              'private_term',
              1,
              limit: 20,
              options: PostFetchOptions(
                cascadeRequest: false,
                searchOptions: SearchOptionValues({'files': domain}),
              ),
            )
            .run();
        return result.fold((_) => false, (_) => true);
      }

      expect(await search('from-another-site'), isFalse);
      expect(await search('tag-service'), isFalse);
      expect(requests.map((r) => r.path), ['/get_services']);
      expect(requests.single.queryParameters, isEmpty);
      expect(await search('local'), isTrue);
      expect(requests.last.path, '/get_files/search_files');
      expect(requests.last.queryParameters['file_service_key'], 'local');
      expect(requests.last.queryParameters['tags'], contains('private_term'));
    },
  );

  group('Hydrus file domains', () {
    final t = Translations();
    const values = SearchOptionValues({'files': 'only-here'});
    const local = HydrusFileDomain(key: 'only-here', name: 'Local');
    const other = HydrusFileDomain(key: 'another', name: 'Other');

    test(
      'pending choices preserve the selection and prevent a broad request',
      () {
        final definitions = hydrusSearchOptionDefinitions(values, t: t);
        expect(definitions.changedOnly(values), values);
        expect(
          definitions.describeChanges(values).single,
          contains(t.hydrus.search_options.checking_domain),
        );
        expect(
          () => hydrusFileQueryFrom(values),
          throwsA(isA<HydrusFileDomainUnavailable>()),
        );
        expect(hydrusFileQueryFrom(null).fileServiceKey, isNull);
      },
    );

    test('an unknown domain stays visible but can never reach getFiles', () {
      final definitions = hydrusSearchOptionDefinitions(
        values,
        t: t,
        fileDomains: [other],
      );
      expect(definitions.changedOnly(values), values);
      final label = definitions.describeChanges(values).single;
      expect(label, contains(t.hydrus.search_options.unavailable_domain));
      expect(label, isNot(contains('only-here')));
      expect(
        () => hydrusFileQueryFrom(values, fileDomains: [other]),
        throwsA(isA<HydrusFileDomainUnavailable>()),
      );
    });

    test('a verified domain is displayed and forwarded', () {
      final definitions = hydrusSearchOptionDefinitions(
        values,
        t: t,
        fileDomains: [other, local],
      );
      expect(definitions.describeChanges(values).single, contains('Local'));
      expect(
        hydrusFileQueryFrom(values, fileDomains: [local]).fileServiceKey,
        local.key,
      );
    });
  });

  test('Danbooru editing accepts one positive tag, never search syntax', () {
    String? edit(String text, {bool typed = false}) => editableFavoriteTag(
      SavedSearch.fromDraft(SavedSearchDraft(tags: [text], typed: typed)),
      const DefaultQueryLanguage(),
    );
    expect(edit('cat_(animal)'), 'cat_(animal)');
    expect(edit('blue eyes', typed: true), 'blue_eyes');
    for (final term in [
      '-dog',
      '~cat',
      'cat -dog',
      'rating:s',
      'cat*',
      'user:someone',
      'cat -dog\n',
    ]) {
      expect(edit(term), isNull, reason: term);
      expect(edit(term, typed: true), isNull, reason: term);
    }
    expect(edit('cat dog'), isNull);
  });
}
