import 'dart:convert';

/// mpv の track-list（JSON）から、映っている映像を時計回りに何回 90 度回せば正しい向きになるかを読む。
///
/// iPhone で縦に撮った動画は「横向きの映像 + 90 度回す印」で保存されている。
/// 映像のトラックが無い（曲を開く途中・音だけ）ときは null
int? quarterTurnsFromTrackList(String json) {
  final Object? tracks;
  try {
    tracks = jsonDecode(json);
  } on FormatException {
    return null;
  }
  if (tracks is! List) return null;
  final videos = [
    for (final t in tracks)
      if (t is Map && t['type'] == 'video' && t['albumart'] != true) t
  ];
  if (videos.isEmpty) return null;
  final video =
      videos.firstWhere((t) => t['selected'] == true, orElse: () => videos.first);
  // 印が無い動画では項目ごと無い
  final degrees = video['demux-rotation'];
  return degrees is num ? (degrees / 90).round() % 4 : 0;
}
