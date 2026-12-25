import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scoreboard/app.dart';
import 'package:scoreboard/data/game_record.dart';
import 'package:scoreboard/data/games_controller.dart';
import 'package:scoreboard/data/platform.dart';
import 'package:scoreboard/data/store.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

void main() {
  test('unreadable saved data is set aside and the app still loads', () async {
    final dir = await Directory.systemTemp.createTemp('scores');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/games.json');
    for (final bytes in [
      [0xff, 0xfe, 0x7b],
      utf8.encode('{"records": ['),
      utf8.encode(
        '{"records": [{"id": "g1", "name": "", '
        '"createdAt": "2026-01-01T00:00:00", "game": '
        '{"version": 1, "rule": "highWins", "players": [], "rounds": []}}]}',
      ),
    ]) {
      await file.writeAsBytes(bytes);
      final data = await FileStore(file).load();
      expect(data.records, isEmpty);
      expect(await File('${file.path}.broken').readAsBytes(), bytes);
    }
  });

  test('saved games come back after a restart', () async {
    final dir = await Directory.systemTemp.createTemp('scores');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/games.json');
    final game = Game.withPlayers(['Ann', '보라']).addPoints('p2', -3);
    final data = AppData(
      keepAwake: false,
      records: [
        GameRecord(
          id: 'g1',
          name: 'Friday',
          createdAt: DateTime(2026),
          game: game,
        ),
      ],
    );
    await FileStore(file).write(jsonEncode(data.toJson()));
    final loaded = await FileStore(file).load();
    expect(loaded.toJson(), data.toJson());
  });

  late MemoryStore store;
  late List<String?> shared;

  setUp(() {
    store = MemoryStore();
    shared = [];
  });

  Future<void> start(
    WidgetTester tester, {
    AppData data = const AppData(),
    String language = 'en',
    Size size = const Size(360, 640),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(store),
          initialDataProvider.overrideWithValue(data),
          wakelockProvider.overrideWithValue((_) async {}),
          shareProvider.overrideWithValue(
            ({String? text, Uint8List? png, Rect? origin}) async =>
                shared.add(text),
          ),
        ],
        child: App(locale: Locale(language)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Game saved() =>
      AppData.fromJson(jsonDecode(store.contents!)).records.last.game;

  GameRecord record(List<String> names, {int rounds = 0, int? target}) {
    var game = Game.withPlayers(names, targetScore: target);
    for (var r = 0; r < rounds; r++) {
      for (final p in game.players) {
        game = game.addPoints(p.id, 123456);
      }
      game = game.finishRound();
    }
    return GameRecord(
      id: 'g1',
      name: '',
      createdAt: DateTime(2026),
      game: game,
    );
  }

  Future<void> tapKey(WidgetTester tester, String label) async {
    final button = find.text(label).last;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('new game, score a round, share the result', (tester) async {
    await start(tester);
    await tapKey(tester, 'New game');
    for (final name in ['Ann', 'Bo']) {
      await tester.enterText(find.byKey(const Key('playerName')), name);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }
    await tapKey(tester, 'Start');
    await tapKey(tester, '+10');
    await tapKey(tester, '+5');
    await tapKey(tester, 'Next');
    await tapKey(tester, '7');
    await tapKey(tester, '±');
    await tapKey(tester, 'Next');
    expect(saved().finishedRounds, 1);
    expect(saved().rounds.first.scores, {'p1': 15, 'p2': -7});

    await tester.tap(find.byTooltip('End game'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'Share text');
    expect(shared.single, '1. Ann: 15\n2. Bo: -7\nRounds: 1');
  });

  testWidgets('input is saved at once and can be undone', (tester) async {
    await start(
      tester,
      data: AppData(
        records: [
          record(['Ann', 'Bo']),
        ],
      ),
    );
    await tester.tap(find.text('Ann, Bo'));
    await tester.pumpAndSettle();
    await tapKey(tester, '4');
    await tapKey(tester, '2');
    expect(saved().rounds.single.scores, {'p1': 42});
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(saved().rounds.single.scores, {'p1': 4});
  });

  testWidgets('reaching the target is announced', (tester) async {
    await start(
      tester,
      data: AppData(
        records: [
          record(['Ann'], target: 10),
        ],
      ),
    );
    await tester.tap(find.text('Ann'));
    await tester.pumpAndSettle();
    await tapKey(tester, '+10');
    await tapKey(tester, 'Next');
    expect(find.text('Target reached'), findsOneWidget);
    await tapKey(tester, 'See result');
    expect(find.text('Share image'), findsOneWidget);
  });

  for (final language in ['en', 'ko']) {
    for (final size in const [Size(360, 640), Size(640, 360)]) {
      testWidgets('12 players, 30 rounds fit $size in $language', (
        tester,
      ) async {
        final names = [for (var i = 0; i < 12; i++) 'Very long player name $i'];
        await start(
          tester,
          data: AppData(records: [record(names, rounds: 30)]),
          language: language,
          size: size,
          textScale: 1.6,
        );
        await tester.tap(find.textContaining('Very long').first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.drag(
          find.byKey(const Key('tableColumns')),
          const Offset(-600, 0),
        );
        // The rows are wider than the screen, so drag within the visible part.
        await tester.drag(
          find.byKey(const Key('tableColumns')),
          const Offset(0, 600),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(
          find.byTooltip(language == 'ko' ? '게임 끝내기' : 'End game'),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('setup, dice and settings fit a small screen in $language', (
      tester,
    ) async {
      await start(tester, language: language, textScale: 1.6);
      await tapKey(tester, language == 'ko' ? '새 게임' : 'New game');
      expect(tester.takeException(), isNull);
      // pageBack() looks for the English tooltip, which ko does not have.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.casino_outlined));
      await tester.pumpAndSettle();
      await tapKey(tester, language == 'ko' ? '굴리기' : 'Roll');
      expect(find.byKey(const Key('diceTotal')), findsOneWidget);
      expect(tester.takeException(), isNull);
      // pageBack() looks for the English tooltip, which ko does not have.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
