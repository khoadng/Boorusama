import 'package:booru_clients/gelbooru.dart';
import 'package:booru_clients/src/gelbooru_v2/parsers/parsers.dart';
import 'package:dio/dio.dart';
import 'package:test/test.dart';

void main() {
  test('reads every tag of the post with its category and count', () {
    final tags = _parse([
      {
        'id': 1,
        'tags': 'some_artist long_hair a_character a_series ai_generated',
        'tag_info': [
          {'tag': 'some_artist', 'type': 'artist', 'count': 9},
          {'tag': 'long_hair', 'type': 'tag', 'count': '1200'},
          {'tag': 'a_character', 'type': 'character', 'count': 40},
          {'tag': 'a_series', 'type': 'copyright', 'count': 300},
          {'tag': 'ai_generated', 'type': 'metadata', 'count': 5000},
        ],
      },
    ]);

    expect(tags.map((t) => (t.name, t.type, t.count)), [
      ('some_artist', 1, 9),
      ('long_hair', 0, 1200),
      ('a_character', 4, 40),
      ('a_series', 3, 300),
      ('ai_generated', 5, 5000),
    ]);
  });

  final malformed = [
    (description: 'an empty body for a missing post', data: ''),
    (
      description: 'a post without tag info',
      data: [
        {'id': 1},
      ],
    ),
    (description: 'no posts', data: <Object>[]),
  ];
  for (final c in malformed) {
    test('returns no tags for ${c.description}', () {
      expect(_parse(c.data), isEmpty);
    });
  }

  test('skips unnamed entries and keeps tags of an unknown type', () {
    final tags = _parse([
      {
        'tag_info': [
          {'type': 'tag', 'count': 3},
          {'tag': '', 'type': 'tag'},
          'junk',
          {'tag': 'new_kind', 'type': 'something_new', 'count': null},
        ],
      },
    ]);

    expect(tags.map((t) => (t.name, t.type, t.count)), [
      ('new_kind', null, null),
    ]);
  });
}

List<TagDto> _parse(Object data) => parseR34TagsApi(
  Response(requestOptions: RequestOptions(), data: data),
  const {},
);
