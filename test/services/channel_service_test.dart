import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:u2b_loop_app/services/channel_service.dart';
import 'package:u2b_loop_app/services/playlist_service.dart';

/// 応答の形は 2026-12-25 に実際に返ってきたもの（要る所だけ）
Map<String, dynamic> _owner(String name) => {
      'contents': {
        'twoColumnWatchNextResults': {
          'results': {
            'results': {
              'contents': [
                <String, dynamic>{},
                {
                  'videoSecondaryInfoRenderer': {
                    'owner': {
                      'videoOwnerRenderer': {
                        'title': {
                          'runs': [
                            {'text': name}
                          ]
                        },
                      },
                    },
                  },
                },
              ],
            },
          },
        },
      },
    };

Map<String, dynamic> _lockup(String id, String title, String first,
        {bool link = true}) =>
    {
      'lockupViewModel': {
        'contentType': 'LOCKUP_CONTENT_TYPE_VIDEO',
        'contentId': id,
        'metadata': {
          'lockupMetadataViewModel': {
            'title': {'content': title},
            'metadata': {
              'contentMetadataViewModel': {
                'metadataRows': [
                  {
                    'metadataParts': [
                      {
                        'text': {
                          'content': first,
                          if (link)
                            'commandRuns': [
                              {
                                'onTap': {
                                  'innertubeCommand': {
                                    'browseEndpoint': {'browseId': 'UC1'}
                                  }
                                }
                              }
                            ],
                        },
                      },
                    ],
                  },
                  {
                    'metadataParts': [
                      {
                        'text': {'content': '791M'}
                      },
                    ],
                  },
                ],
              },
            },
          },
        },
      },
    };

void main() {
  test('持ち主の名前を読む。日本語も化けない', () async {
    late http.Request sent;
    final client = MockClient((req) async {
      sent = req;
      return http.Response.bytes(utf8.encode(jsonEncode(_owner('米津玄師'))), 200);
    });
    expect(await ChannelService.fetchName('SX_ViT4Ra7k', client: client), '米津玄師');
    expect(sent.url.host, 'www.youtube.com');
    expect((jsonDecode(sent.body) as Map)['videoId'], 'SX_ViT4Ra7k');
  });

  test('連名（共同投稿）の動画は先頭のチャンネル', () {
    Map<String, dynamic> collaborators(List<String> names) => {
          'showDialogCommand': {
            'listItems': [
              for (final n in names)
                {
                  'listItemViewModel': {
                    'title': {'content': n}
                  }
                },
            ],
          },
        };
    expect(
        ChannelService.parseName({
          'videoOwnerRenderer': {
            'navigationEndpoint': collaborators(['YOASOBI', 'Ayase'])
          }
        }),
        'YOASOBI');
    final row = _lockup('x8VYWazR5mE', '夜に駆ける', 'YOASOBI and Ayase', link: false);
    (row['lockupViewModel'] as Map<String, dynamic>)['metadata'] = {
      'lockupMetadataViewModel': {
        'title': {'content': '夜に駆ける'},
        'image': collaborators(['YOASOBI', 'Ayase']),
      },
    };
    expect(PlaylistService().videosIn([row]).single.channel, 'YOASOBI');
  });

  test('持ち主の無い応答（無い動画）は null、断られたら例外', () async {
    final none = MockClient((_) async => http.Response('{}', 200));
    expect(await ChannelService.fetchName('aaaaaaaaaaa', client: none), isNull);
    final refused = MockClient((_) async => http.Response('', 429));
    expect(ChannelService.fetchName('aaaaaaaaaaa', client: refused), throwsException);
  });

  test('プレイリストの一覧からチャンネル名も読む（新しい形・古い形）', () {
    final videos = PlaylistService().videosIn({
      'contents': [
        _lockup('BQ0mxQXmLsk', 'Havana', 'Camila Cabello'),
        // チャンネルの行が無いときに、再生回数をチャンネル名にしない
        _lockup('xpVfcZ0ZcFM', "God's Plan", '1.6B', link: false),
        {
          'playlistVideoRenderer': {
            'videoId': 'x8VYWazR5mE',
            'title': {
              'runs': [
                {'text': '夜に駆ける'}
              ]
            },
            'shortBylineText': {
              'runs': [
                {'text': 'YOASOBI'}
              ]
            },
          },
        },
      ],
    });
    expect([for (final v in videos) (v.title, v.channel)], [
      ('Havana', 'Camila Cabello'),
      ("God's Plan", null),
      ('夜に駆ける', 'YOASOBI'),
    ]);
  });
}
