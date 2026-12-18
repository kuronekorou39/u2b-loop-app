import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/utils/natural_compare.dart';

void main() {
  test('数字は数として比べる（2 が 10 より前）', () {
    final titles = ['10. Ending', '2. Song', '1. Intro', 'Bonus'];
    titles.sort(naturalCompare);
    expect(titles, ['1. Intro', '2. Song', '10. Ending', 'Bonus']);
  });

  test('同じ番号なら続きの文字で、大文字小文字は区別しない', () {
    expect(naturalCompare('Track 01 b', 'track 1 A'), greaterThan(0));
    expect(naturalCompare('abc', 'ABC'), 0);
    expect(naturalCompare('a', 'a1'), lessThan(0));
  });
}
