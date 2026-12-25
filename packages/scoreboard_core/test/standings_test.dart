import 'package:scoreboard_core/scoreboard_core.dart';
import 'package:test/test.dart';

Game play(
  List<int> scores, {
  ScoringRule rule = ScoringRule.highWins,
  int? target,
}) {
  var game = Game.withPlayers(
    [for (var i = 0; i < scores.length; i++) 'P$i'],
    rule: rule,
    targetScore: target,
  );
  for (var i = 0; i < scores.length; i++) {
    game = game.addPoints('p${i + 1}', scores[i]);
  }
  return game;
}

void main() {
  test('competition and dense ties', () {
    final game = play([5, 9, 9, 2]);
    expect(game.standings().map((s) => s.rank), [1, 1, 3, 4]);
    expect(
      game.standings(ties: TieStyle.dense).map((s) => s.rank),
      [1, 1, 2, 3],
    );
    expect(game.standings().map((s) => s.behindLeader), [0, 0, 4, 7]);
  });

  test('low score wins', () {
    final table = play([5, -1, 3], rule: ScoringRule.lowWins).standings();
    expect(table.map((s) => s.player.id), ['p2', 'p3', 'p1']);
    expect(table.map((s) => s.behindLeader), [0, 4, 6]);
  });

  test('running totals count blanks as zero', () {
    var game = play([3]).finishRound().startRound().finishRound();
    game = game.addPoints('p1', -5);
    expect(game.runningTotals('p1'), [3, 3, -2]);
  });

  test('target counts only after the round ends', () {
    final open = play([100, 40], target: 100);
    expect(open.isOver, isFalse);
    expect(open.winners, isEmpty);
    final done = open.finishRound();
    expect(done.isOver, isTrue);
    expect(done.winners.single.id, 'p1');
  });

  test('with low wins the target ends the game for the lowest', () {
    final game =
        play([100, 40], rule: ScoringRule.lowWins, target: 100).finishRound();
    expect(game.reachedTarget.single.id, 'p1');
    expect(game.winners.single.id, 'p2');
  });

  test('empty game and unknown player', () {
    expect(Game().standings(), isEmpty);
    expect(Game().isOver, isFalse);
    expect(() => Game().total('p1'), throwsArgumentError);
  });
}
