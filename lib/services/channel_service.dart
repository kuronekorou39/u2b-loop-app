import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// 動画のチャンネル名を 1 本ずつ取る。
///
/// 再生画面の下に出る持ち主の欄だけを頼む（返ってくるのは 1 本 1KB 弱）。
/// 動画の情報（videos.get）や oEmbed の名前は「DrakeVEVO」のようなチャンネルそのものの名前で、
/// プレイリストの一覧に出る「Drake」と違うので、混ぜると同じ人が 2 つに割れる。
/// この欄はプレイリストの一覧と同じ名前になる
class ChannelService {
  ChannelService._();

  static const _fields = 'contents.twoColumnWatchNextResults.results.results'
      '.contents.videoSecondaryInfoRenderer.owner.videoOwnerRenderer'
      // 連名（共同投稿）の動画は title が無く、押すと出る一覧に名前が並ぶ
      '(title,navigationEndpoint.showDialogCommand.panelLoadingStrategy'
      '.inlineContent.dialogViewModel.customContent.listViewModel.listItems'
      '.listItemViewModel.title.content)';

  static final _url = Uri.https('www.youtube.com', '/youtubei/v1/next',
      {'prettyPrint': 'false', 'fields': _fields});

  static const _timeout = Duration(seconds: 15);

  /// チャンネル名。動画が無い・非公開などで持ち主が返ってこなければ null。
  /// 通信できない・断られたときは例外
  static Future<String?> fetchName(String videoId, {http.Client? client}) async {
    final c = client ?? http.Client();
    try {
      final res = await c
          .post(
            _url,
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({
              'context': {
                'client': {
                  'clientName': 'WEB',
                  'clientVersion': '2.20250101.00.00',
                  // プレイリストの一覧（PlaylistService）と同じ言語にそろえる
                  'hl': 'en',
                },
              },
              'videoId': videoId,
            }),
          )
          .timeout(_timeout);
      if (res.statusCode != HttpStatus.ok) {
        throw HttpException('チャンネル名: ${res.statusCode}');
      }
      return parseName(jsonDecode(utf8.decode(res.bodyBytes)));
    } finally {
      if (client == null) c.close();
    }
  }

  /// 連名（共同投稿）の動画の、先頭のチャンネル名。「A and B」のまま使うと
  /// A の曲が別のまとまりに割れるので、1 つに決める
  static String? firstCollaborator(Object? node) {
    if (node is Map) {
      final item = node['listItemViewModel'];
      if (item is Map) {
        final title = item['title'];
        final name = title is Map ? title['content'] : null;
        if (name is String && name.trim().isNotEmpty) return name;
      }
    }
    final children = node is Map
        ? node.values
        : node is List
            ? node
            : const <Object?>[];
    for (final v in children) {
      final found = firstCollaborator(v);
      if (found != null) return found;
    }
    return null;
  }

  /// 応答の中から持ち主の名前を探す
  static String? parseName(Object? node) {
    if (node is Map) {
      final owner = node['videoOwnerRenderer'];
      if (owner is Map) {
        final title = owner['title'];
        final runs = title is Map ? title['runs'] : null;
        if (runs is List) {
          final name =
              runs.map((r) => r is Map ? r['text'] : null).whereType<String>().join();
          if (name.trim().isNotEmpty) return name;
        }
        return firstCollaborator(owner);
      }
      for (final v in node.values) {
        final found = parseName(v);
        if (found != null) return found;
      }
    } else if (node is List) {
      for (final v in node) {
        final found = parseName(v);
        if (found != null) return found;
      }
    }
    return null;
  }
}
