/// YouTube のチャンネル名を、曲をまとめる見出しに使える形にする
class ChannelName {
  ChannelName._();

  /// YouTube が自動で作る曲のチャンネル（「Eve - Topic」）の後ろを外す
  static final _topic = RegExp(r'\s+-\s+Topic$');
  static final _spaces = RegExp(r'\s+');

  /// 画面に出す名前
  static String clean(String raw) =>
      raw.trim().replaceFirst(_topic, '').replaceAll(_spaces, ' ');

  /// 同じまとまりかを比べる値（大文字小文字と空白の違いは無視する）
  static String key(String name) =>
      clean(name).toLowerCase().replaceAll(_spaces, '');
}
