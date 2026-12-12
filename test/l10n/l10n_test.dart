import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:u2b_loop_app/core/audio/audio_quality.dart';
import 'package:u2b_loop_app/core/audio/dj_level.dart';
import 'package:u2b_loop_app/core/l10n.dart';
import 'package:u2b_loop_app/core/loop/region_edit_controller.dart';
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/l10n/app_localizations.dart';
import 'package:u2b_loop_app/models/loop_region.dart';
import 'package:u2b_loop_app/providers/language_provider.dart';
import 'package:u2b_loop_app/screens/settings/advanced_settings_screen.dart';

void main() {
  late Directory dir;
  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('u2b_l10n_test');
    Hive.init(dir.path);
    await Hive.openBox(AppBoxes.settingsName, bytes: Uint8List(0));
  });
  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });
  tearDown(() => L10n.use(L10n.ja));

  test('日本語と英語でキーがそろっていて、英語に日本語が残っていない', () {
    Map<String, dynamic> arb(String lang) => jsonDecode(
        File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;
    Iterable<String> keys(Map<String, dynamic> m) =>
        m.keys.where((k) => !k.startsWith('@'));
    final ja = arb('ja');
    final en = arb('en');
    expect(keys(en).toSet(), keys(ja).toSet());
    final japanese = RegExp(r'[\u3040-\u30ff\u4e00-\u9fff]');
    for (final k in keys(en)) {
      expect(en[k], isNot(matches(japanese)), reason: k);
    }
  });

  test('端末の言語のいちばん上が日本語なら日本語、ほかは英語', () {
    expect(L10n.resolve(const [Locale('ja', 'JP'), Locale('en')]), L10n.ja);
    expect(L10n.resolve(const [Locale('en', 'US'), Locale('ja')]), L10n.en);
    expect(L10n.resolve(const [Locale('fr')]), L10n.en);
    expect(L10n.resolve(null), L10n.en);
  });

  test('画面の外の文字は use で切り替わる', () {
    expect(L10n.current.settingsTitle, '設定');
    L10n.use(const Locale('en'));
    expect(L10n.current.settingsTitle, 'Settings');
  });

  test('既定の区間名は、どちらの言語で作った曲でも「付けたまま」と分かる', () {
    for (final locale in [L10n.ja, L10n.en]) {
      L10n.use(locale);
      final region = LoopRegion(id: 'r', name: RegionEditController.defaultName(0));
      for (final shown in [L10n.ja, L10n.en]) {
        L10n.use(shown);
        expect(region.isDefaultFirstName, isTrue, reason: '$locale → $shown');
      }
    }
    expect(LoopRegion(id: 'r', name: 'サビ').isDefaultFirstName, isFalse);
  });

  test('つなぎ方などのラベルも言語で切り替わる', () {
    expect(DjLevel.pro.label, 'ガチ');
    expect(AudioQuality.hq('AAC 128kbps').label, '高音質 AAC 128kbps');
    L10n.use(L10n.en);
    expect(DjLevel.pro.label, 'Pro');
    expect(AudioQuality.hq('AAC 128kbps').label, 'HQ AAC 128kbps');
  });

  for (final size in const [Size(360, 640), Size(800, 360)]) {
    testWidgets('設定で英語にするとその場で切り替わり、保存され、溢れない（$size）', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await AppBoxes.settings.delete(SettingsKeys.appLanguage);
      await tester.pumpWidget(ProviderScope(
        child: Consumer(
          builder: (_, ref, _) => MaterialApp(
            locale: ref.watch(languageProvider).locale ?? L10n.ja,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const AdvancedSettingsScreen(),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('表示・再生'), findsOneWidget);
      await tester.tap(find.byType(DropdownButton<AppLanguage>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(find.text('Display & Playback'), findsOneWidget);
      expect(find.text('Normalize volume'), findsOneWidget);
      expect(AppBoxes.settings.get(SettingsKeys.appLanguage), 'english');
      expect(tester.takeException(), isNull);
    });
  }
}
