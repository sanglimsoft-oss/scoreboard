// Walks through the main screens with made-up data. To save them for the README:
// SHOTS=1 flutter test test/readme
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scoreboard/app.dart';
import 'package:scoreboard/data/game_record.dart';
import 'package:scoreboard/data/games_controller.dart';
import 'package:scoreboard/data/platform.dart';
import 'package:scoreboard/data/store.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

import 'shot.dart';

GameRecord _record(String id, String name, int day, List<List<int>> rounds) {
  var game = Game.withPlayers(['Ann', 'Ben', 'Chloe', 'Dan'], targetScore: 200);
  for (final round in rounds) {
    for (final (i, p) in game.players.indexed) {
      game = game.addPoints(p.id, round[i]);
    }
    game = game.finishRound();
  }
  return GameRecord(
    id: id,
    name: name,
    createdAt: DateTime(2026, 12, day),
    game: game,
  );
}

void main() {
  setUpAll(loadShotFonts);

  testWidgets('screenshots', (tester) async {
    usePhone(tester);
    final data = AppData(
      records: [
        _record('g1', 'Family night', 5, [
          [30, 12, 25, 18],
          [22, 40, 8, 31],
        ]),
        _record('g2', 'Dice league', 12, [
          [14, 22, 9, 30],
          [18, 11, 26, 7],
          [25, 5, 30, 12],
        ]),
        _record('g3', 'Friday cards', 19, [
          [21, 35, 14, 28],
          [40, 12, 33, 19],
          [17, 26, 45, 8],
          [32, 29, 11, 24],
        ]),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(MemoryStore()),
          initialDataProvider.overrideWithValue(data),
          wakelockProvider.overrideWithValue((_) async {}),
        ],
        child: const App(locale: Locale('en')),
      ),
    );
    await tester.pumpAndSettle();
    await saveShot(tester, 'home');

    await tester.tap(find.text('Friday cards'));
    await tester.pumpAndSettle();
    await saveShot(tester, 'board');

    await tester.tap(find.byTooltip('End game'));
    await tester.pumpAndSettle();
    await saveShot(tester, 'result');
  });
}
