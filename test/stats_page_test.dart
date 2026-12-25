import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scoreboard/data/game_record.dart';
import 'package:scoreboard/data/games_controller.dart';
import 'package:scoreboard/features/stats/stats_page.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

void main() {
  testWidgets('counts wins and averages of ended games', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = AppData(
      records: [
        GameRecord(
          id: 'g1',
          name: '',
          createdAt: DateTime(2026),
          endedAt: DateTime(2026),
          game: Game.withPlayers(['Ann', 'Bo']).addPoints('p1', 10),
        ),
      ],
    );
    // A round stays open until everyone has a score.
    final record = data.records.single;
    final finished = data.copyWith(
      records: [
        GameRecord(
          id: record.id,
          name: record.name,
          createdAt: record.createdAt,
          endedAt: record.endedAt,
          game: record.game.addPoints('p2', 4),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [initialDataProvider.overrideWithValue(finished)],
        child: const MaterialApp(home: StatsPage()),
      ),
    );

    expect(find.text('Played 1 · Won 1 (100%) · Average 10.0'), findsOneWidget);
    expect(find.text('Played 1 · Won 0 (0%) · Average 4.0'), findsOneWidget);
  });
}
