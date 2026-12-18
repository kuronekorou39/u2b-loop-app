/// 文字列の中の数字を数として比べる並び（「2. 曲」が「10. 曲」より前）。
/// 大文字小文字は区別しない。数字以外は文字の順
int naturalCompare(String a, String b) {
  final x = a.toLowerCase(), y = b.toLowerCase();
  var i = 0, j = 0;
  while (i < x.length && j < y.length) {
    final cx = x.codeUnitAt(i), cy = y.codeUnitAt(j);
    if (_isDigit(cx) && _isDigit(cy)) {
      final si = i, sj = j;
      while (i < x.length && _isDigit(x.codeUnitAt(i))) {
        i++;
      }
      while (j < y.length && _isDigit(y.codeUnitAt(j))) {
        j++;
      }
      final nx = BigInt.parse(x.substring(si, i));
      final ny = BigInt.parse(y.substring(sj, j));
      final c = nx.compareTo(ny);
      if (c != 0) return c;
      continue;
    }
    if (cx != cy) return cx.compareTo(cy);
    i++;
    j++;
  }
  return (x.length - i).compareTo(y.length - j);
}

bool _isDigit(int c) => c >= 0x30 && c <= 0x39;
