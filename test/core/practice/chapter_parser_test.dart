import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/practice/chapter_parser.dart';

void main() {
  List<Chapter> parse(String text, {int durationMs = 211000}) =>
      ChapterParser.parse(text, durationMs: durationMs);

  test('説明文の中のチャプターを読む（実際の TAB 動画の形）', () {
    final chapters = parse('''
This video will help you learn how to play an easy fingerstyle guitar cover.

https://www.patreon.com/simpleguitartabs

--Chapters--

00:00 - Part 1
00:25 - Part 2
00:49 - Part 3
01:37 - Part 4
02:01 - Part 4
02:25 - Part 2
03:01 - Part 1
03:18 - End
''');
    expect(chapters.map((c) => c.name), [
      'Part 1',
      'Part 2',
      'Part 3',
      'Part 4',
      'Part 4 (2)',
      'Part 2 (2)',
      'Part 1 (2)',
      'End',
    ]);
    expect(chapters.first, (name: 'Part 1', startMs: 0, endMs: 25000));
    expect(chapters[3].startMs, 97000);
    expect(chapters[3].endMs, 121000);
    expect(chapters.last.endMs, 211000);
  });

  test('時刻の書き方いろいろ', () {
    final chapters = parse('''
0:00 Intro
[1:05] サビ
(2:10) - 間奏
1:02:03 : 終わり
''', durationMs: 4000000);
    expect(chapters.map((c) => (c.name, c.startMs)), [
      ('Intro', 0),
      ('サビ', 65000),
      ('間奏', 130000),
      ('終わり', 3723000),
    ]);
  });

  test('時刻が行の終わりにある形', () {
    final chapters = parse('Intro 0:00\nVerse - 0:30\nChorus (1:00)');
    expect(chapters.map((c) => (c.name, c.startMs)),
        [('Intro', 0), ('Verse', 30000), ('Chorus', 60000)]);
  });

  test('前の行より進んでいない時刻と、動画より長い時刻は捨てる', () {
    final chapters = parse('0:00 A\n1:00 B\n0:30 C\n9:00 D\n2:00 E');
    expect(chapters.map((c) => c.name), ['A', 'B', 'E']);
    expect(chapters.last.endMs, 211000);
  });

  test('時刻の行が 1 つだけならチャプターではない', () {
    expect(parse('サビは 1:05 から\nよろしく'), isEmpty);
    expect(parse(''), isEmpty);
  });

  test('名前が無ければ番号、長ければ区間名の長さに収める', () {
    final chapters =
        parse('0:00\n0:30 ${'あ' * 30}\n1:00 ${'あ' * 30}');
    expect(chapters[0].name, 'チャプター 1');
    expect(chapters[1].name, 'あ' * 20);
    expect(chapters[2].name, '${'あ' * 16} (2)');
    expect(chapters[2].name.length, 20);
  });

  test('動画の長さが分からなければ、最後のチャプターの終わりは未設定', () {
    final chapters = parse('0:00 A\n1:00 B', durationMs: 0);
    expect(chapters.last.endMs, isNull);
  });
}
