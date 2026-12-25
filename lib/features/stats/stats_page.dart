import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

import '../../core/tr.dart';
import '../../data/games_controller.dart';

/// Games, wins and averages per player name over the ended games.
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Records are oldest first, so the latest spelling of a name is shown.
    final stats = playerStats(
      ref
          .watch(gamesProvider)
          .records
          .where((r) => r.isEnded)
          .map((r) => r.game),
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Player stats', '전적'))),
      body: SafeArea(
        child: stats.isEmpty
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(SlGap.l),
                  child: Text(
                    context.tr(
                      'No stats yet. Finish a game to see wins and averages.',
                      '아직 전적이 없습니다. 게임을 끝내면 승수와 평균이 보입니다.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView.builder(
                itemCount: stats.length,
                itemBuilder: (context, index) {
                  final player = stats[index];
                  final games = player.games;
                  final wins = player.wins;
                  final rate = (player.winRate * 100).round();
                  final average = player.averageScore.toStringAsFixed(1);
                  return ListTile(
                    title: Text(player.name),
                    subtitle: Text(
                      context.tr(
                        'Played $games · Won $wins ($rate%) · Average $average',
                        '$games판 · $wins승 ($rate%) · 평균 $average점',
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
