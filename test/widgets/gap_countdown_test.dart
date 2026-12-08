import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/theme/app_theme.dart';
import 'package:u2b_loop_app/models/loop_state.dart';
import 'package:u2b_loop_app/providers/loop_provider.dart';
import 'package:u2b_loop_app/widgets/loop/gap_countdown.dart';

class _FakeLoop extends StateNotifier<LoopState> implements LoopNotifier {
  _FakeLoop() : super(const LoopState());

  void gap(Duration? length) => state = state.copyWith(
      isInGap: length != null,
      gapEndsAt: () => length == null ? null : DateTime.now().add(length));

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late _FakeLoop loop;
  setUp(() => loop = _FakeLoop());

  Future<void> pumpCountdown(WidgetTester tester,
      {double? beatMs, int beats = 0}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [loopProvider.overrideWith((ref) => loop)],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 202,
            child: GapCountdown(beatMs: beatMs, beats: beats),
          ),
        ),
      ),
    ));
  }

  testWidgets('周の間でなければ何も出さない', (tester) async {
    await pumpCountdown(tester);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('残りの秒数を数える。周の間が終わると消える', (tester) async {
    await pumpCountdown(tester);
    loop.gap(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('3'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.text('2'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('1'), findsOneWidget);

    loop.gap(null);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('1 秒に満たない間には出さない', (tester) async {
    await pumpCountdown(tester);
    loop.gap(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('カウントイン: 最後の拍数ぶんは拍の番号、その前は輪だけ', (tester) async {
    await pumpCountdown(tester, beatMs: 500, beats: 4);
    loop.gap(const Duration(seconds: 3));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('3'), findsNothing);
    expect(find.text('1'), findsNothing);

    // 残り 1.9 秒 = 4 拍ぶんに入った → 1 拍目
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.text('1'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('2'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('4'), findsOneWidget);
  });
}
