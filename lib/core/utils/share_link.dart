/// プレイリストの共有リンクの形。中身（データ）はどちらも同じ。
///
/// - 送るときは Web 版の URL にする。アプリを入れていない人も、そのままブラウザで開ける。
///   データは `#` より後ろなので、サーバーへは送られない
/// - 受け取りは両方。`u2bloop://` は v1.161.0 までのリンクと、Web 版の「アプリで開く」で使う
class ShareLink {
  ShareLink._();

  static const _appScheme = 'u2bloop://';
  static const _web = 'https://kuronekorou39.github.io/u2b-loop/#s=';

  /// データは base64url。末尾の `=` は、渡ってくる途中で %3D になることがある
  static final _data = RegExp(
      '^(?:${_appScheme}share/|${RegExp.escape(_web)})([A-Za-z0-9_=%-]+)');

  static String forData(String data) => '$_web$data';

  /// 共有リンクのつもりで入力されたものか（中身が壊れているかは見ない）
  static bool matches(String url) =>
      url.startsWith(_appScheme) || url.startsWith(_web);

  /// 共有リンクならデータの部分。違えば null
  static String? dataOf(String url) => _data.firstMatch(url)?.group(1);
}
